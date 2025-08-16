
%{
    #include<bits/stdc++.h>
    using namespace std;

    #include "a4.tab.h"

    void yyerror(const char* s);

    int ln = 1;
%}

%%

if {return IF;}
goto {return GOTO;}
print {return PRINT;}
read {return READ;}
[0-9]+ {yylval.intval = atoi(yytext); return INT;}
[a-zA-Z][a-zA-Z0-9]*[:] {yylval.strval = strdup(yytext); return LABEL;}
[a-zA-Z][a-zA-Z0-9]* {yylval.strval = strdup(yytext); return ID;}
"==" {yylval.strval = strdup(yytext); return COMP;}
"!=" {yylval.strval = strdup(yytext); return COMP;}
"<=" {yylval.strval = strdup(yytext); return COMP;}
">=" {yylval.strval = strdup(yytext); return COMP;}
"<" {yylval.strval = strdup(yytext); return COMP;}
">" {yylval.strval = strdup(yytext); return COMP;}
[\=\!\-\+\*\/] {return *yytext;}


[ \t]
[\n] {ln++;}
[\r] {}


%%

int yywrap(void){
    return 1;
}
