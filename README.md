# LUMI — Lexical Analyzer (Flex)

**Author:** BERIMANA Alain David 

A lexical analyzer (scanner) for the small LUMI programming language, written with Flex.
It reads a LUMI program on standard input and prints one line per token and one line per lexical error.

---

## 1. Project structure

```
BERIMANA/
    lumi.l          <- the analyzer (Flex source)
    rapport.pdf     <- the report
    tests/
        t01.lumi    <- test program
        t01.attendu <- expected output, written by hand before running
        ...
        t09.lumi
        t09.attendu
```

The `.obtenu` files created when the tests run are **not** part of the submission.

---

## 2. Build and run

Build with **exactly** the imposed command:

```bash
flex -o lumi.c lumi.l && gcc lumi.c -o lumi
```

Run it on a LUMI program:

```bash
./lumi < programme.lumi
```

### In Google Colab

```python
!apt-get -qq install -y flex > /dev/null      # Colab has no Flex: reinstall in every session
%cd /content/BERIMANA
!flex -o lumi.c lumi.l && gcc lumi.c -o lumi && echo "Compilation OK"
!./lumi < exemple1.lumi
```

- `%%writefile lumi.l` as the first line of a cell saves that cell into a file.
- `!` runs a shell command.
- `%cd` changes folder. `!cd` does not work: the change is lost on the next line.

---

## 3. Output format

```
<line> <TYPE> <lexeme>
<line> ERREUR <code> <lexeme>
```

- Fields are separated by **one single space**.
- Line numbers start at 1.
- The program prints nothing else: no prompt, no debug output, no accents in its messages.

Example: `var taux = 2.5;` on line 2 gives:

```
2 MOT_CLE var
2 IDENT taux
2 AFFECT =
2 REEL 2.5
2 DELIM ;
```

---

## 4. Tokens recognized (Part A)

| Type       | Flex pattern                                              | Examples               |
|------------|-----------------------------------------------------------|------------------------|
| `MOT_CLE`  | `"var"\|"si"\|"alors"\|"sinon"\|"fin"\|"tantque"\|"faire"\|"afficher"` | `var`, `tantque`       |
| `IDENT`    | `{LETTRE}({LETTRE}\|{CHIFFRE}\|_)*`                        | `x`, `taux`, `sinonsi` |
| `REEL`     | `{CHIFFRE}+"."{CHIFFRE}+`                                 | `3.14`, `10.0`         |
| `ENTIER`   | `{CHIFFRE}+`                                              | `0`, `42`, `007`       |
| `OP_COMP`  | `"=="\|"!="\|"<="\|">="\|"<"\|">"`                        | `<=`, `!=`             |
| `AFFECT`   | `"="`                                                     | `=`                    |
| `OP_ARITH` | `[-+*/]`                                                  | `+`, `-`, `*`, `/`     |
| `DELIM`    | `[(),;]`                                                  | `(`, `)`, `,`, `;`     |
| (ignored)  | `[ \t\r\n]+`                                              | spaces, tabs, newlines |
| error      | `.` (last rule)                                           | `@`, `$`, `.` alone    |

with `LETTRE [a-zA-Z]` and `CHIFFRE [0-9]`.

---

## 5. How the analyzer chooses a rule

Flex applies two rules, in this order:

1. **Longest match.** At each position, the rule that matches the most characters wins.
   - `<=` gives one `OP_COMP`, not `<` then `=`.
   - `3.14` gives one `REEL`, not `ENTIER 3`.
   - `sinonsi` gives an `IDENT`: the IDENT rule matches 7 characters, the keyword `sinon` only 5.
2. **First rule wins a tie.** When two rules match the same length, the one written first wins.
   - `si` is matched by both the keyword rule and IDENT, with 2 characters each.
   - The keywords are written **before** IDENT, so `si` is a `MOT_CLE`.
   - In the reverse order, Flex warns `rule cannot be matched` and every keyword comes out as `IDENT`. This was tested.

The catch-all rule `.` is written **last**, so it wins only when no other rule matches.

---

## 6. Traps handled

| Input        | Output                                         | Reason                                         |
|--------------|------------------------------------------------|------------------------------------------------|
| `2.`         | `ENTIER 2`, `ERREUR caractere_inconnu .`       | A real needs at least one digit after the point |
| `.5`         | `ERREUR caractere_inconnu .`, `ENTIER 5`       | A real needs at least one digit before the point |
| `3.14.15`    | `REEL 3.14`, `ERREUR ... .`, `ENTIER 15`       | Longest match, then scanning resumes            |
| `===`        | `OP_COMP ==`, `AFFECT =`                       | Longest match, read from left to right          |
| `<==>`       | `OP_COMP <=`, `AFFECT =`, `OP_COMP >`          | Same rule                                       |
| `!` alone    | `ERREUR caractere_inconnu !`                   | Only `!=` exists in LUMI                        |
| `_x`         | `ERREUR caractere_inconnu _`, `IDENT x`        | An identifier must start with a letter          |
| `Var`, `SI`  | `IDENT`                                        | Keywords are lowercase only                     |
| `si x>=2.50alors` | `si`, `x`, `>=`, `2.50`, `alors`          | Tokens are found even without spaces            |

**Escaping the point.** In a Flex pattern, `.` means "any character". The real-number rule must use `"."` or `\.`.
Without it, `3a4` and even `3 4` would be read as `REEL`. This was tested.

---

## 7. Design choices

The statement does not cover these two cases, so the analyzer makes the following choices:

- **`\r` is ignored as a blank.** Files saved on Windows end each line with `\r\n`. Without this, every line would produce an error.
- **An accented character such as `é` produces one error, not one error per byte.** In UTF-8, `é` takes two bytes. The rule `[\xC0-\xFF][\x80-\xBF]*` reads the whole character.

Both rules can be removed without affecting anything else.

---

## 8. Skeleton notes (Flex catches)

- `%option noyywrap` is required. The imposed command has no `-lfl`, so without it the link step fails with `undefined reference to yywrap`.
- `%option yylineno` makes Flex count lines itself in `yylineno`.
- `main()` must be written in `lumi.l`, because there is no `-lfl` to provide one.
- In the rules section, a `/* comment */` must be **indented**. At column 0, Flex reads it as a pattern.
- Every action calls `token(...)` or `erreur(...)`, so the output format is always the same.

---

## 9. Tests

| Test | What it checks                                                 |
|------|----------------------------------------------------------------|
| t01  | The statement's example: `var x = 10;`                         |
| t02  | Full example 1 (step 6)                                        |
| t03  | Keywords and identifiers: `Var`, `SI`, `sinonsi`, `finale`, `fin_`, `si2` |
| t04  | Numbers: `007`, `2.`, `.5`, `3.14.15`, `x.5`                   |
| t05  | Operators written together: `===`, `<==>`, `!` alone, `x=-1`   |
| t06  | Unknown characters: `@ $ % _ ~ ? [ ] { } : & \| ^`             |
| t07  | Empty lines and tabs, to check line numbers                    |
| t08  | Tokens written with no spaces between them                     |
| t09  | Empty file: no output                                          |

Each `.attendu` file was written **by hand, before** running the analyzer.

Run all the tests (Colab cell):

```bash
%%bash
for f in tests/*.lumi; do
    b=${f%.lumi}
    ./lumi < $f > $b.obtenu
    if diff -q $b.attendu $b.obtenu > /dev/null; then
        echo "OK     $f"
    else
        echo "ECHEC  $f"
    fi
done
```

When a test fails, `diff tests/tNN.attendu tests/tNN.obtenu` shows the lines that differ.
Then ask which one is wrong: the analyzer, or the expected output?

**Current result: 9 / 9 tests OK.**

---

## 10. Status and next steps

- [x] Part A: keywords, identifiers, integers, reals, operators, delimiters, blanks, `caractere_inconnu`
- [ ] Part B: strings (`CHAINE`), comments `#` and `(* ... *)`, errors `nombre_mal_forme`, `ident_trop_long`, `chaine_non_fermee`, `commentaire_non_ferme`, and the final `--- BILAN ---`
