%{
#include <cstdlib>
#include <cstring>
#include <iostream>
#include <map>
#include <string>
#include <queue>
#include <cstdio>
void yyerror(const char*);
int yylex(void);
std::map<std::string, std::string> mp;
extern char* yytext;
extern int yylineno;
%}

// Precedence and associativity
%token EXPO
%left '+' '-'
%left '*' '/'
%right EXPO

%union {
    int value;
    float fvalue;
    char cval;
    char strval[256];
}

// Token types
%token PRINTF WHILE FOR IF ELSE RETURN EQ
%token<value> NUMBER
%token<fvalue> FLOAT
%token<cval> CHAR
%token<strval> VAR
%token<strval> VTYPE 
%token<strval> SENT
%%

// Grammar rules
program: lines;

lines: lines line | line;

line : print_stmt 
     | decl_stmt 
     | assign_stmt 
     | while_stmt 
     | for_stmt 
     | if_stmt 
     | return_stmt
     | function_decl
     | function_call;

print_stmt: PRINTF '(' SENT ',' vars ')' ';' | PRINTF '(' SENT ')' ';';

vars: vars_p ',' vars 
    | vars_p ;
    
vars_p: VAR| VAR '[' expr ']'| VAR '[' expr ']' '[' expr ']'|expr;

var_fdec: var_f ',' var_fdec | var_f;

var_f : VAR| expr|CHAR|SENT|VAR '[' expr ']'|VAR '[' expr ']' '[' expr ']';

decl_stmt: VTYPE assigns ';';

assign_stmt: VAR EQ expr ';'
           | VAR '[' expr ']' EQ expr ';'
           | VAR '[' expr ']' '[' expr ']' EQ expr ';'
           | VAR EQ VAR '(' var_fdec ')' ';'
           |VAR EQ CHAR ';'
           |VAR '['expr']' EQ CHAR ';'
           |VAR '['expr']' '['expr']' EQ CHAR ';';

assign: VAR EQ expr| VAR| VAR '[' expr ']'{
    std::string s = $1;
    mp[s] = "[]";
}| VAR '[' expr ']' '[' expr ']'{
    std::string s = $1;
    mp[s] = "[][]";
}| VAR EQ VAR '(' var_fdec ')';

assigns : assign ',' assigns | assign;

expr: expr '+' expr 
    | expr '-' expr 
    | expr '*' expr 
    | expr '/' expr 
    | expr EXPO expr 
    | '(' expr ')' 
    | NUMBER 
    | FLOAT 
    | VAR {
        std::string s = $1;
        if(mp[s] == "[]"){
            std::cerr << yylineno<<std::endl;
            exit(1);
        }
    }
    | VAR '[' expr ']'{
        std::string s = $1;
        if(mp[s] == "[][]"){
            std::cerr << yylineno <<std::endl;
            exit(1);
        }
    }
    | VAR '[' expr ']' '[' expr ']'
    | VAR '(' var_fdec ')'
    | '-' NUMBER 
    | '-' FLOAT
    | '-' VAR{
        std::string s = $2;
        if(mp[s] == "[]"){
            std::cerr << yylineno<<std::endl;
            exit(1);
        }
    }
    | '-' '(' expr ')'
    | '-' VAR '[' expr ']'{
        std::string s = $2;
        if(mp[s] == "[][]"){
            std::cerr << yylineno <<std::endl;
            exit(1);
        }
    }
    | '-' VAR '[' expr ']' '[' expr ']'
    | '-' VAR '(' var_fdec ')';

condition: expr '<' expr 
         | expr '>' expr 
         | expr EQ EQ expr 
         | expr '!' EQ expr 
         | expr '<' EQ expr 
         | expr '>' EQ expr
         | expr;

while_stmt: WHILE '(' condition ')' body;

for_stmt: FOR '(' assign_stmt condition ';' VAR EQ expr ')' body
        | FOR '(' decl_stmt condition ';' VAR EQ expr ')' body
        | FOR '(' ';' condition ';' VAR EQ expr ')' body;

body: '{' lines '}' | line;

if_stmt: IF '(' condition ')' body 
       | IF '(' condition ')' body ELSE body;

return_stmt: RETURN expr ';' | RETURN ';';

function_decl: VTYPE VAR '(' pars ')' '{' lines '}';

pars: par_dec ',' pars| par_dec|;

par_dec: VTYPE VAR| VTYPE VAR '[' expr ']'| VTYPE VAR '[' expr ']' '[' expr ']'|VTYPE VAR '['']'| VTYPE VAR '['']' '['expr']';

function_call: VAR '(' var_fdec ')' ';'| VAR '(' ')' ';';
%%

void yyerror(const char* s){
    std::cerr << yylineno << std::endl;
    exit(1);
}

int main(void){
    yyparse();
    return 0;
}
