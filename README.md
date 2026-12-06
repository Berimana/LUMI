

# LUMI — Lexical Analyzer (Flex)

**Author:** BERIMANA Alain David

A lexical analyzer (scanner) for the small LUMI programming language, written with Flex.
It reads a LUMI program on standard input. For each token it prints one line, and for each
lexical error one line. At the end it prints a summary: `--- BILAN ---` followed by one
counter per token type.

---

## 1. Repository layout

```
.
├── BERIMANA_R2
│   ├── exemple1.lumi
│   ├── exemple2.lumi
│   ├── exemple3.lumi
│   ├── lumi
│   ├── lumi.c
│   ├── lumi.l
│   └── tests
│       ├── t01.attendu
│       ├── t01.lumi
│       ├── t01.obtenu
│       ├── t02.attendu
│       ├── t02.lumi
│       ├── t02.obtenu
│       ├── t03.attendu
│       ├── t03.lumi
│       ├── t03.obtenu
│       ├── t04.attendu
│       ├── t04.lumi
│       ├── t04.obtenu
│       ├── t05.attendu
│       ├── t05.lumi
│       ├── t05.obtenu
│       ├── t06.attendu
│       ├── t06.lumi
│       ├── t06.obtenu
│       ├── t07.attendu
│       ├── t07.lumi
│       ├── t07.obtenu
│       ├── t08.attendu
│       ├── t08.lumi
│       ├── t08.obtenu
│       ├── t09.attendu
│       ├── t09.lumi
│       ├── t09.obtenu
│       ├── t10.attendu
│       ├── t10.lumi
│       ├── t10.obtenu
│       ├── t11.attendu
│       ├── t11.lumi
│       ├── t11.obtenu
│       ├── t12.attendu
│       ├── t12.lumi
│       ├── t12.obtenu
│       ├── t13.attendu
│       ├── t13.lumi
│       ├── t13.obtenu
│       ├── t14.attendu
│       ├── t14.lumi
│       ├── t14.obtenu
│       ├── t15.attendu
│       ├── t15.lumi
│       ├── t15.obtenu
│       ├── t16.attendu
│       ├── t16.lumi
│       ├── t16.obtenu
│       ├── t17.attendu
│       ├── t17.lumi
│       ├── t17.obtenu
│       ├── t18.attendu
│       ├── t18.lumi
│       ├── t18.obtenu
│       ├── t19.attendu
│       ├── t19.lumi
│       ├── t19.obtenu
│       ├── t20.attendu
│       ├── t20.lumi
│       └── t20.obtenu
├── LUMI.ipynb
└── README.md
```

**What to submit:** only `lumi.l`, `rapport.pdf` and `tests/`.
The `.obtenu` files, `lumi.c` and `lumi` are generated, so they are not submitted.
The Colab notebook builds the zip with `-x "*.obtenu"`.

For the project, `rapport.pdf` 

---

## 2. Build, run, test

Build with command:

```bash
flex -o lumi.c lumi.l && gcc lumi.c -o lumi
```

Run on a program:

```bash
./lumi < programme.lumi
```

Run every test:

```bash
bash run_tests.sh
```

### In Google Colab
Open the notebook and use **Runtime → Run all**.
Colab deletes every file in `/content` when the session restarts, so run all the cells again after each restart.
Compiling never creates the tests: they are written by the `%%writefile tests/...` cells.

| Colab syntax          | Meaning                                                    |
|-----------------------|------------------------------------------------------------|
| `%%writefile f`       | Saves the **whole cell** into file `f`                     |
| `%writefile` (one `%`)| Wrong: the rest of the cell runs as Python (`IndentationError`) |
| `!cmd`                | Runs one shell command                                     |
| `%%bash`              | The whole cell is a shell script                           |
| `%cd dir`             | Changes folder (`!cd` does not last)                       |

---

## 3. Output format

```
<line> <TYPE> <lexeme>
<line> ERREUR <code> <lexeme>
--- BILAN ---
MOT_CLE n
IDENT n
ENTIER n
REEL n
CHAINE n
OP_ARITH n
OP_COMP n
AFFECT n
DELIM n
ERREUR n
```

- Fields are separated by one single space, and line numbers start at 1.
- The program prints nothing else.
- The 10 counters are always printed, in this exact order, even when they are 0.

---

## 4. Rules, in file order

With `LETTRE [a-zA-Z]` and `CHIFFRE [0-9]`:

| #  | Pattern | Result |
|----|---------|--------|
| 1  | `[(),;]` | `DELIM` |
| 2  | `(?i:"var"\|"si"\|"alors"\|"sinon"\|"fin"\|"tantque"\|"faire"\|"afficher")` | `MOT_CLE` (E7: case-insensitive) |
| 3  | `{LETTRE}({LETTRE}\|{CHIFFRE}\|_)*` | `IDENT`, or `ident_trop_long` if `yyleng > 16` |
| 4  | `{CHIFFRE}+("."{CHIFFRE}+)?({LETTRE}\|_)({LETTRE}\|{CHIFFRE}\|_)*` | `nombre_mal_forme` |
| 5  | `{CHIFFRE}+"."{CHIFFRE}+` | `REEL` |
| 6  | `{CHIFFRE}+` | `ENTIER` |
| 7  | `"=="\|"!="\|"<="\|">="\|"<"\|">"` | `OP_COMP` |
| 8  | `"="` / `[-+*/]` | `AFFECT` / `OP_ARITH` |
| 9  | `\"([^"\\\n]\|\\.)*\"` | `CHAINE` |
| 10 | `\"([^"\\\n]\|\\.)*\\?` | `chaine_non_fermee` |
| 11 | `"#"[^\n]*` | ignored (line comment) |
| 12 | `"(*"` | enter state `COMMENTAIRE` |
| 13 | `<COMMENTAIRE>` rules: `"(*"`, `"*)"`, text, `"*"`, `"("`, `\n`, `<<EOF>>` | nesting depth (E6), `commentaire_non_ferme` |
| 14 | `[ \t\r\n]+` | ignored (blanks) |
| 15 | `[\xC0-\xFF][\x80-\xBF]*` | `caractere_inconnu` (one UTF-8 character) |
| 16 | `.` | `caractere_inconnu`, **always last** |

---

## 5. How Flex chooses, and the conflicts

1. **Longest match first.** At each position, the rule matching the most characters wins.
2. **Then the first rule written.** On a tie in length, the earlier rule wins.

| Conflict | Resolved by | Example |
|----------|-------------|---------|
| Keyword vs IDENT | **order**: keywords are written first | `si` → `MOT_CLE`. Reversed order gives `rule cannot be matched`. |
| Keyword inside an identifier | longest match | `sinonsi`: 7 characters beat 5 → `IDENT` |
| `nombre_mal_forme` vs `ENTIER` / `REEL` | longest match | `12abc` gives **one** error, not `ENTIER 12` + `IDENT abc` |
| `CHAINE` vs `chaine_non_fermee` | longest match (the closing `"` adds 1) | `"abc"` → `CHAINE`; `"abc` → error |
| `(*` vs `(`, `<=` vs `<`, `==` vs `=` | longest match | `(*` opens a comment |
| `.` (unknown character) | written **last** | only wins when nothing else matches |

**The point must be escaped** in `REEL`: written `"."`. A bare `.` means "any character",
so `3a4` would become a `REEL`. This was tested.

---

## 6. Comments with a Flex state

- `%x COMMENTAIRE` declares an **exclusive** state. Inside it, only the `<COMMENTAIRE>` rules are active.
- `"(*"` saves `yylineno` into `ligne_debut_commentaire`, then calls `BEGIN(COMMENTAIRE)`.
- The `\n` read inside the comment still increase `yylineno`. That is why the line has to be saved at the start.
- `<COMMENTAIRE><<EOF>>` prints `commentaire_non_ferme` with the **saved** line and the lexeme `(*`, then calls `yyterminate()`.

---

## 7. Extensions

### E6: nested comments
- `(* a (* b *) c *)` is a single comment.
- A counter `profondeur` goes up at each `(*` and down at each `*)`. The analyzer goes back to `INITIAL` only when it reaches 0.
- The text rule becomes `[^*(\n]+`, plus a rule for a lone `(`. Otherwise an inner `(*` would be swallowed as text.
- **Conflict:** the base rule says "the first `*)` closes". On `(* un (* deux *) c`, the base analyzer prints `IDENT c`, while E6 reports `commentaire_non_ferme`.
- **Limits:**
  - strings are not read inside comments: `(* "*)" *)` closes at the first `*)` ;
  - `(*)` opens a comment ;
  - only the line of the outermost `(*` is reported.

### E7: case-insensitive keywords
- `SI`, `Si` and `si` are all `MOT_CLE`. Flex's `(?i:...)` matches each letter in both cases.
- The lexeme is printed as written.
- **Conflict:** t03 contained `Var` and `SI` as `IDENT`, so its expected output was updated.
- `SINONSI` and `VARIABLE` stay `IDENT`, thanks to the longest match.
- **Limits:** the lexeme is not normalized, and only ASCII letters are handled.

---

## 8. Tests (20 / 20 passing)

Every `.attendu` file was written by hand, including the summary, and is compared with `diff`.

| Test | What it checks |
|------|----------------|
| t01, t02 | `var x = 10;` and the full example 1 |
| t03 | keywords vs identifiers: `sinonsi`, `finale`, `fin_`, plus `Var` and `SI` (E7) |
| t04 | numbers: `007`, `2.`, `.5`, `3.14.15` |
| t05 | operators written together: `===`, `<==>`, `!` alone, `x=-1` |
| t06, t07 | unknown characters; empty lines and tabs (line numbers) |
| t08 | tokens with no spaces: `2.50alors` gives `nombre_mal_forme` |
| t09 | empty file: summary only, all counters at 0 |
| t10, t11 | examples 2 and 3 from the statement |
| t12 | comments: `#`, `(**)`, `(*)*)`, stars, a lone `*)` |
| t13 | strings: `""`, `\"`, `\\`, `#` inside a string, two unclosed strings |
| t14 | `12abc`, `3.5kg`, `7_`, `1.2.3a`, `2.x` (not malformed) |
| t15 | identifier of 16 characters accepted, 17 rejected |
| t16 | unclosed comment opened on line 2 |
| t17, t18 | E6: normal nesting; trap: nesting never closed |
| t19, t20 | E7: mixed case; trap: `SINONSI`, `sI`, `2SI` |

---

## 9. Design choices not covered by the statement

- `\r` is ignored as a blank, so files saved on Windows work.
- An accented character such as `é` produces **one** `caractere_inconnu` error, not one error per UTF-8 byte.

---

## 10. Known limits and possible improvements

| Limit | Possible improvement |
|-------|----------------------|
| Only the line is reported, not the column | track the column in `YY_USER_ACTION` |
| `99999999999999999999999` is accepted as an `ENTIER` | check overflow with `strtol` and `errno` |
| Escapes are not checked (`"a\q"` is accepted) | add an `echappement_invalide` error |
| No multi-line strings; strings ignored inside comments | a dedicated state for strings |
| `nombre_mal_forme` swallows the whole word; an unclosed comment hides the rest of the file | finer error recovery |
| ASCII letters only; the 16-character limit counts bytes | accept UTF-8 letters |
| Tokens are only printed | `return` token codes for Bison, plus a symbol table |
| No exponents, hexadecimal numbers or booleans | extensions E1, E2, E3 |

---

## 11. Flex and Colab traps met along the way

- `%option noyywrap` and a `main()` written in `lumi.l` are required, because the imposed command has no `-lfl`.
- In the rules section, a `/* comment */` must be **indented**. At column 0, Flex reads it as a pattern.
- `flex-o` (missing space) gives `bash: flex-o: command not found`.
- `%writefile` with one `%` gives an `IndentationError`: the test file was run as Python.
- `\lstinline` cannot go inside `tabularx` in LaTeX: use a plain `tabular`.