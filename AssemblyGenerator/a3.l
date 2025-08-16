
%{
    #include<bits/stdc++.h>
    using namespace std;

    #include "a3.tab.h"

    void yyerror(const char* s);

    int ln = 1;
%}

%%
if {return IF;}
goto {return GOTO;}
return {return RETURN;}
retval {return RETVAL;}
call {return CALL;}
global {return GLOBAL;}
GLOBAL {return GLOBAL_STR;}
[\+\-\*\/\!\(\)\:\=\[\]] {return *yytext;}
"<=" {yylval.strval = strdup(yytext); return COND;}
"==" {yylval.strval = strdup(yytext); return COND;}
">=" {yylval.strval = strdup(yytext); return COND;}
"<" {yylval.strval = strdup(yytext); return COND;}
">" {yylval.strval = strdup(yytext); return COND;}
"!=" {yylval.strval = strdup(yytext); return COND;}
"&&" { yylval.strval = strdup(yytext); return COND;}
"||" { yylval.strval = strdup(yytext); return COND;}
\"([^\"]|\\\"|\\0|\\\\|\\n)*\" {yylval.strval = strdup(yytext); return STRING;}
\'([^\']|\\\'|\\0|\\\\|\\n)\' {yylval.strval = strdup(yytext); return CHAR;}
param[0-9]+ {yylval.strval = strdup(yytext); return PARAM;}
[a-zA-Z_][a-zA-Z0-9_]* {yylval.strval = strdup(yytext); return ID;}
[L][0-9]+[:] {yylval.strval = strdup(yytext); return LABEL;}
[0-9]+ {yylval.intval = atoi(yytext); return INT;}
[\n] {ln++;}
[\r\t ] {}


%%

int yywrap(void){
    return 1;
}
