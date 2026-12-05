%option noyywrap
%option yylineno
%{
/* ========================================================
   Projet LUMI -- BERIMANA_REZA_R1 -- Etape 1 (partie A)
   Compilation : flex -o lumi.c lumi.l && gcc lumi.c -o lumi
   Execution   : ./lumi < programme.lumi
   ======================================================== */
#include <stdio.h>

/* Affiche un token au format impose : <ligne> <TYPE> <lexeme> */
void token(const char *type) {
    printf("%d %s %s\n", yylineno, type, yytext);
}

/* Affiche une erreur au format impose : <ligne> ERREUR <code> <lexeme> */
void erreur(const char *code) {
    printf("%d ERREUR %s %s\n", yylineno, code, yytext);
}
%}

LETTRE   [a-zA-Z]
CHIFFRE  [0-9]

%%
  /* ---- Exemple deja ecrit : les delimiteurs ---- */
[(),;]          { token("DELIM"); }

  /* ---- Mots-cles : AVANT les identificateurs.
          "var" : meme longueur pour les deux regles -> la 1re gagne. ---- */
"var"|"si"|"alors"|"sinon"|"fin"|"tantque"|"faire"|"afficher"  { token("MOT_CLE"); }

  /* ---- Identificateurs : "sinonsi" (7 car.) bat "sinon" (5 car.) ---- */
{LETTRE}({LETTRE}|{CHIFFRE}|_)*   { token("IDENT"); }

  /* ---- Nombres : "3.14" -> REEL (plus long que ENTIER "3").
          "2." et ".5" ne sont pas des reels : le "." reste seul. ---- */
{CHIFFRE}+"."{CHIFFRE}+   { token("REEL"); }
{CHIFFRE}+                { token("ENTIER"); }

  /* ---- Operateurs : "<=" (2 car.) bat "<" (1 car.), "==" bat "=" ---- */
"=="|"!="|"<="|">="|"<"|">"   { token("OP_COMP"); }
"="                           { token("AFFECT"); }
[-+*/]                        { token("OP_ARITH"); }

  /* ---- Espaces, tabulations et retours a la ligne : ignores.
          \r en plus : fichiers enregistres sous Windows. ---- */
[ \t\r\n]+      { }

  /* ---- Caractere accentue (UTF-8 = plusieurs octets) : une seule erreur ---- */
[\xC0-\xFF][\x80-\xBF]*   { erreur("caractere_inconnu"); }

  /* ---- Tout autre caractere : erreur (a garder en DERNIER) ---- */
.               { erreur("caractere_inconnu"); }
%%

int main(void) {
    yylex();
    return 0;
}
