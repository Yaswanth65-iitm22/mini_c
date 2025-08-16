%{
   #include "CS22B036.tab.h"
   #include <iostream>
   #include <bits/stdc++.h>
   #include <cstdlib>
   void yyerror(const char*);
%}

%option yylineno

%%

int|float|char {strcpy(yylval.strval, yytext); return VTYPE; } 

[\[\]\(\)\{\}] { return *yytext; }

\"(\\.|[^"])*\" { strcpy(yylval.strval, yytext); return SENT; }
\'(\\.|[^'])*\' { yylval.cval = yytext[1]; return CHAR; }
printf { return PRINTF;}

while {return WHILE;}

for {return FOR;}

if {return IF;}

else {return ELSE;}

return {return RETURN;}

= {return EQ;}

\*\* {return EXPO;}

[;+\-*/,] {return *yytext;}

[!<>] {return *yytext;}

[0-9]+ {yylval.value = atoi(yytext); return NUMBER;}

[0-9]+\.[0-9]+f? {yylval.fvalue = atof(yytext); return FLOAT;}

[a-zA-Z][a-zA-Z0-9_]* { strcpy(yylval.strval, yytext);return VAR;}

[\r] {}

[ \n\t] {}

. { yyerror("unknown character");}

%%

int yywrap(void){
   return 1;
}