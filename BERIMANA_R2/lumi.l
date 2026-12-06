%option noyywrap
%option yylineno
%{
/* ========================================================
   Projet LUMI -- BERIMANA_R2 -- Partie B
   Extensions : E6 (commentaires imbriques), E7 (mots-cles sans casse)
   Compilation : flex -o lumi.c lumi.l && gcc lumi.c -o lumi
   Execution   : ./lumi < programme.lumi
   ======================================================== */
#include <stdio.h>
#include <string.h>

/* ---- Bilan : un compteur par type, dans l'ordre impose ---- */
#define NB_TYPES 10
const char *noms[NB_TYPES] = { "MOT_CLE", "IDENT", "ENTIER", "REEL", "CHAINE",
                               "OP_ARITH", "OP_COMP", "AFFECT", "DELIM", "ERREUR" };
int compteurs[NB_TYPES];               /* variable globale : tout a 0 au depart */

void compter(const char *type) {
    for (int i = 0; i < NB_TYPES; i++)
        if (strcmp(noms[i], type) == 0) { compteurs[i]++; return; }
}

/* Affiche un token au format impose : <ligne> <TYPE> <lexeme> */
void token(const char *type) {
    printf("%d %s %s\n", yylineno, type, yytext);
    compter(type);
}

/* Affiche une erreur au format impose : <ligne> ERREUR <code> <lexeme> */
void erreur(const char *code) {
    printf("%d ERREUR %s %s\n", yylineno, code, yytext);
    compter("ERREUR");
}

/* Ligne du "(*" le plus exterieur : yylineno aura avance a la fin du fichier */
int ligne_debut_commentaire;

/* E6 : profondeur d'imbrication des commentaires (* ... *) */
int profondeur = 0;
%}

LETTRE   [a-zA-Z]
CHIFFRE  [0-9]

 /* Etat EXCLUSIF : dans un commentaire (* ... *), seules les regles
    prefixees par <COMMENTAIRE> sont actives. */
%x COMMENTAIRE

%%
  /* ---- Delimiteurs ---- */
[(),;]          { token("DELIM"); }

  /* ---- Mots-cles : AVANT les identificateurs.
          "var" : meme longueur pour les deux regles -> la 1re gagne.
          E7 : (?i: ... ) ignore la casse -> "SI", "Si", "si" sont des
          mots-cles. Le lexeme est affiche tel qu'il est ecrit. ---- */
(?i:"var"|"si"|"alors"|"sinon"|"fin"|"tantque"|"faire"|"afficher")  { token("MOT_CLE"); }

  /* ---- Identificateurs : "sinonsi" (7 car.) bat "sinon" (5 car.).
          yyleng = longueur du lexeme : au-dela de 16, c'est une erreur. ---- */
{LETTRE}({LETTRE}|{CHIFFRE}|_)*   {
                    if (yyleng > 16) erreur("ident_trop_long");
                    else             token("IDENT");
                }

  /* ---- Nombre colle a une lettre ou a "_" : "2x", "3.5kg".
          Plus long match : "2x" (2 car.) bat ENTIER "2" (1 car.),
          donc on obtient UNE erreur sur le mot entier. ---- */
{CHIFFRE}+("."{CHIFFRE}+)?({LETTRE}|_)({LETTRE}|{CHIFFRE}|_)*   { erreur("nombre_mal_forme"); }

  /* ---- Nombres : "3.14" -> REEL (plus long que ENTIER "3").
          "2." et ".5" ne sont pas des reels : le "." reste seul. ---- */
{CHIFFRE}+"."{CHIFFRE}+   { token("REEL"); }
{CHIFFRE}+                { token("ENTIER"); }

  /* ---- Operateurs : "<=" (2 car.) bat "<" (1 car.), "==" bat "=" ---- */
"=="|"!="|"<="|">="|"<"|">"   { token("OP_COMP"); }
"="                           { token("AFFECT"); }
[-+*/]                        { token("OP_ARITH"); }

  /* ---- Chaines, sur une seule ligne.
          A l'interieur : tout sauf " \ et retour a la ligne, ou bien
          un \ suivi d'un caractere (\" et \\ ne ferment donc pas). ---- */
\"([^"\\\n]|\\.)*\"       { token("CHAINE"); }

  /* ---- Chaine non fermee : meme debut, sans guillemet final.
          Si la chaine est fermee, la regle CHAINE est plus longue d'un
          caractere et gagne. Le lexeme s'arrete avant le \n. ---- */
\"([^"\\\n]|\\.)*\\?      { erreur("chaine_non_fermee"); }

  /* ---- Commentaire # : jusqu'a la fin de la ligne (\n exclu) ---- */
"#"[^\n]*       { }

  /* ---- Commentaire (* ... *) : "(*" (2 car.) bat "(" (1 car.).
          E6 : les commentaires s'imbriquent. "profondeur" compte les
          "(*" encore ouverts ; on ne sort que quand elle revient a 0. ---- */
"(*"            { ligne_debut_commentaire = yylineno; profondeur = 1; BEGIN(COMMENTAIRE); }

<COMMENTAIRE>"(*"       { profondeur++; }
<COMMENTAIRE>"*)"       { profondeur--; if (profondeur == 0) BEGIN(INITIAL); }
<COMMENTAIRE>[^*(\n]+   { }   /* texte sans etoile ni parenthese */
<COMMENTAIRE>"*"        { }   /* etoile seule, pas suivie de ")" */
<COMMENTAIRE>"("        { }   /* parenthese seule, pas suivie de "*" */
<COMMENTAIRE>\n         { }   /* yylineno compte quand meme la ligne */
<COMMENTAIRE><<EOF>>    {
                    printf("%d ERREUR commentaire_non_ferme (*\n", ligne_debut_commentaire);
                    compter("ERREUR");
                    BEGIN(INITIAL);
                    yyterminate();
                }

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

    /* Bilan : apres yylex(), quand tout le fichier a ete lu */
    printf("--- BILAN ---\n");
    for (int i = 0; i < NB_TYPES; i++)
        printf("%s %d\n", noms[i], compteurs[i]);
    return 0;
}
