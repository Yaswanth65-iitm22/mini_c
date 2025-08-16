
%{
    #include<bits/stdc++.h>
    using namespace std;

    #include "a2.tab.h"

    void yyerror(const char* s);

    int ln = 1;
%}

%%

\"(.*)\" {yylval.strval= strdup(yytext); return STRING_INP;}

\/\/.*$ {}


int {yylval.strval = strdup(yytext); return TYPE;}
char {yylval.strval = strdup(yytext); return TYPE;}
\'[a-zA-Z0-9]\' {yylval.strval = strdup(yytext); return CHAR;}
if {return IF;}
else {return ELSE;}

"<=" {yylval.strval = strdup(yytext); return COND;}
"==" {yylval.strval = strdup(yytext); return COND;}
">=" {yylval.strval = strdup(yytext); return COND;}
"<" {yylval.strval = strdup(yytext); return COND;}
">" {yylval.strval = strdup(yytext); return COND;}
"!=" {yylval.strval = strdup(yytext); return COND;}
"&&" { return AND;}
"||" { return OR;}
"!" {return '!';}

for {return FOR;}
while {return WHILE;}

return {return RETURN;}

\*[ \t]*\* {return '^';}

[+\-\*\/] {return *yytext;}

[a-zA-Z_][a-zA-Z_0-9]* {yylval.strval = strdup(yytext); return NAME;}
[0-9]+ {yylval.intval = atoi(yytext); return NUM;}
[\{\}\(\)\;\=\,] {return *yytext;}
"[" {return *yytext;}
"]" {return *yytext;}

[ \t]
[\n] {ln++;}
[\r] {}


%%

int yywrap(void){
    return 1;
}
