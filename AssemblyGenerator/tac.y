%{
	#include <iostream>
	#include <string.h>
	#include <stdlib.h>
    #include <bits/stdc++.h>
    using namespace std;
	void yyerror(const char *);
	int yylex(void);
    extern char *yytext;
    string lvalue;
    int line_number = 1;
    int t_num = 1, L_num = 1;
    bool is_global = true, in_decl = false;
    string loop_start;
    map<string, bool> global_variables;
    map<string, bool> local_variables;
    vector<string> func_temp;
    bool in_cond = false;
    struct R_Node {
        string content;
        string arr = "";
    };
    struct P_Node {
        vector<string> params;
        vector<string> charArrs;
    };
    struct C_Node {
        string content;
        string true_label;
        string false_label;
        string start_label;
        string end_label;
        int flag = -1;  // -1 -> leaf, 0 -> AND, 1 -> OR, 2 -> NOT
        int par = -1;
        C_Node* left = NULL;
        C_Node* right = NULL;
        vector<string> code;
    };
    C_Node* curr_C;
    string gen_t()
    {
        string str = "t";
        str += to_string(t_num);
        t_num++;
        return str;
    }
    string gen_L()
    {
        string str = "L";
        str += to_string(L_num);
        L_num++;
        return str;
    }
    
    void genConditionList(C_Node* root)
    {
        if(root->flag == -1){           // leaf Node
            string str = "";
            str += "if ("; str += root->content; str += ") goto "; str += root->true_label;
            (root->code).push_back(str);
            str = "";
            str += "goto "; str += root->false_label;
            (root->code).push_back(str);
            return;
        }
        else if(root->flag == 0) {      // AND node
            // left child has same if-else labels
            if(root->left==NULL)
            {
                cout << "AND node has no left child!!!!!!!!\n";
                exit(1);
            }
            (root->left)->true_label = gen_L();
            (root->left)->false_label = root->false_label;

            genConditionList(root->left);


            // right child has same else label, but new if label
            if(root->right==NULL)
            {
                cout << "AND node has no right child!!!!!!!!\n";
                exit(1);
            }
            (root->right)->true_label = root->true_label;
            (root->right)->false_label = root->false_label;

            genConditionList(root->right);

            for(auto str: (root->left)->code){
                (root->code).push_back(str);
            }
            string str = (root->left)->true_label; str += ":";
            (root->code).push_back(str);
            for(auto str: (root->right)->code){
                (root->code).push_back(str);
            }
        }
        else if (root->flag == 1){                          // OR node
            // left child has same if label, new else label
            if(root->left==NULL)
            {
                cout << "OR node has no left child!!!!!!!!\n";
                exit(1);
            }
            (root->left)->true_label = root->true_label;
            (root->left)->false_label = gen_L();
            
            genConditionList(root->left);

            // right child has same if-else labels
            if(root->right==NULL)
            {
                cout << "OR node has no right child!!!!!!!!\n";
                exit(1);
            }
            (root->right)->true_label = root->true_label;
            (root->right)->false_label = root->false_label;

            genConditionList(root->right);


            for(auto str: (root->left)->code){
                (root->code).push_back(str);
            }
            string str = (root->left)->false_label; str += ":";
            (root->code).push_back(str);
            for(auto str: (root->right)->code){
                (root->code).push_back(str);
            }
        }
        else {              // NOT node
            // left child has opposite if - else labels
            if(root->left==NULL)
            {
                cout << "NOT node has no left child!!!!!!!!\n";
                exit(1);
            }
            (root->left)->true_label = root->false_label;
            (root->left)->false_label = root->true_label;
            
            genConditionList(root->left);
            for(auto str: (root->left)->code){
                (root->code).push_back(str);
            }
        }
    }
%}

%union {
    int int_val;
    float float_val;
    char char_val;
    char *str_val;
    struct R_Node* r_node;
    struct C_Node* c_node;
    struct P_Node* p_node;
}

%token <str_val> IDENTIFIER STRING_LITERAL INT_CONST FLOAT_CONST CHAR_CONST

%token IF ELSE WHILE FOR RETURN PRINTF
%token INT CHAR FLOAT VOID HEADER
%token EQ_OP NE_OP LE_OP GE_OP
%token EXP_OP INC_OP DEC_OP
%token OR AND NOT


%left OR
%left AND
%right NOT
%right  '<' '>' EQ_OP NE_OP LE_OP GE_OP
%left   '+' '-'
%left   '*' '/'
%left   EXP_OP 
%left   INC_OP DEC_OP

%type<r_node> constant variable expression arithmetic_expression comparison_expression function_call string_l 
%type<c_node> condition condition_list condition_expression condition_statement for_change
%type<p_node> print_parameters function_call_params function_parameter_list

%start program

%%

program: HEADER lines

lines:
    oneline
    | lines oneline 

oneline:
    variable_declaration ';'
    | function_declaration

type_specifier: VOID
    | INT {in_decl = true;}
    | CHAR {in_decl = true;}
    | FLOAT

variable_declaration:
    type_specifier  declaration_list {
        in_decl = false;
    }

declaration_list:
    declaration_list ',' variable { 
        if(is_global) {
            cout << "global " << $3->content << $3->arr << endl;
            global_variables[$3->content] = true;
        } 
        local_variables[$3->content] = true; 
    }
    | declaration_list ',' variable '=' { 
            if(is_global) {
                cout << "global " << $3->content << $3->arr << endl;
                global_variables[$3->content] = true;
            }
            local_variables[$3->content] = true; 
        } expression {cout << $3->content << $3->arr  << " = " <<  $6->content << endl; }
    | variable { 
        if(is_global) {
            cout << "global " << $1->content << $1->arr << endl;
            global_variables[$1->content] = true;
        } 
        local_variables[$1->content] = true; 
    }
    | variable '=' { 
            if(is_global) { 
                cout << "global " << $1->content << $1->arr <<endl; 
                global_variables[$1->content] = true;
            } 
            local_variables[$1->content] = true; 
        } expression { cout << $1->content << $1->arr << " = " <<  $4->content << endl; }

variable: 
    IDENTIFIER {
        $$ = new R_Node();
        $$->content = (string)$1;
    }
    | IDENTIFIER '[' expression ']' { 
        if(in_decl){
            if(is_global){
        cout<<"GLOBAL ";
        }
        cout<<$1<<" "<<$3->content<<endl;
        }
        $$ = new R_Node();
        string str = (string)$1;
        $$->content = str;
        str = "["; str += $3->content; str += "]";
        $$->arr = str;
    }
    | IDENTIFIER '[' ']' { 
        $$ = new R_Node();
        string str = (string)$1;
        $$->content = str;
        str = "["; str += "]";
        $$->arr = str;
    }

function_declaration:
    type_specifier IDENTIFIER '(' function_parameter_list ')' {
        is_global = false; 
        local_variables = global_variables;
        cout << (string)$2 << ":" << endl;
        int param_num = 1;
        int l = ($4->params).size();
        for(int i=0; i<($4->charArrs).size(); i++){
            cout << ($4->charArrs)[i] << endl;
        }
        for(int i = l-1; i>=0; i--)
        {
            cout <<  ($4->params)[i] << " = " << "param" << param_num << endl;
            local_variables[($4->params)[i]] = true;
            param_num++;
        }
    }
    '{' statements '}' 
    { 
        is_global = true; 
        local_variables.clear();
    }

function_parameter_list:
    function_parameter_list ',' type_specifier IDENTIFIER {
        $$ = new P_Node();
        ($$->params).push_back((string)$4);
        for(auto str: $1->params){
            ($$->params).push_back(str);
        }
    }
    | function_parameter_list ',' type_specifier IDENTIFIER '[' ']' {
        $$ = new P_Node();
        ($$->params).push_back((string)$4);
        ($$->charArrs).push_back((string)$4 + " t");
        for(auto str: $1->params){
            ($$->params).push_back(str);
        }
        for(auto str: $1->charArrs){
            ($$->charArrs).push_back(str);
        }
    }
    | type_specifier IDENTIFIER {
        $$ = new P_Node();
        ($$->params).push_back((string)$2);
    }
    | type_specifier IDENTIFIER '[' ']' {
        $$ = new P_Node();
        ($$->params).push_back((string)$2);
        ($$->charArrs).push_back((string)$2 + " t");
    }
    | { $$ = new P_Node(); }

statements: 
    | statements statement
 
statement:
    assignment_statement ';' 
    | condition_statement       
    | iteration_statement      
    | return_statement ';'      
    | printf_statement ';'
    | variable_declaration ';'
    | function_call ';'         
    | unary_expression ';'      

assignment_statement:
    variable '=' expression {
        cout << $1->content << $1->arr << " = " <<  $3->content << endl;
        if(local_variables[$1->content]==false){
            cout << "undefined variable " << $1->content;
            exit(1);
        } 
    }

condition_statement:
    IF '(' {in_cond = true; func_temp.clear();}condition_list {in_cond = false;} ')' {
        // $3 is the root of condition list tree
        $4->true_label = gen_L();
        $4->false_label = gen_L();
        $4->end_label = gen_L();
        genConditionList($4);
        for(auto str: $4->code)
        {
            cout << str << endl;
        }
        cout << $4->true_label << ":" << endl;
    }
    body {
        cout << "goto " << $4->end_label <<endl;
        curr_C = $4;
    } else_part {
        cout << $4->end_label << ":" << endl;
    }
    
else_part:
    ELSE {
        cout << curr_C->false_label << ":" << endl;
        curr_C = NULL;
    } body 
    | {
        cout << curr_C->false_label << ":" << endl;
        curr_C = NULL;
    }


condition_list:
    condition_list AND condition_list {
        $$ = new C_Node();
        $$->flag = 0;
        $$->left = $1; $1->par = 0;
        $$->right = $3; $3->par = 0;
    }
    | condition_list OR condition_list {
        $$ = new C_Node();
        $$->flag = 1;
        $$->left = $1; $1->par = 1;
        $$->right = $3; $3->par = 1;
    }
    | condition { 
        $$ = $1; 
    }
    | '(' condition_list ')' {
        $$ = $2;
    }
    | NOT '(' condition_list ')' {
        $$ = new C_Node();
        $$->flag = 2;
        $$->left = $3; $3->par = 2;
    }

condition: 
    condition_expression EQ_OP condition_expression {
        $$ = new C_Node();
        for(auto str: $1->code){
            $$->code.push_back(str);
        }
        for(auto str: $3->code){
            $$->code.push_back(str);
        }
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content; str += " == "; str += $3->content;
        $$->code.push_back(str);
    }
    | condition_expression NE_OP condition_expression {
        $$ = new C_Node();
        for(auto str: $1->code){
            $$->code.push_back(str);
        }
        for(auto str: $3->code){
            $$->code.push_back(str);
        }
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content; str += " != "; str += $3->content;
        $$->code.push_back(str);
    }
    | condition_expression LE_OP condition_expression {
        $$ = new C_Node();
        for(auto str: $1->code){
            $$->code.push_back(str);
        }
        for(auto str: $3->code){
            $$->code.push_back(str);
        }
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content; str += " <= "; str += $3->content;
        $$->code.push_back(str);
    }
    | condition_expression GE_OP condition_expression {
        $$ = new C_Node();
        for(auto str: $1->code){
            $$->code.push_back(str);
        }
        for(auto str: $3->code){
            $$->code.push_back(str);
        }
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content; str += " >= "; str += $3->content;
        $$->code.push_back(str);
    }
    | condition_expression '<' condition_expression {
        $$ = new C_Node();
        for(auto str: $1->code){
            $$->code.push_back(str);
        }
        for(auto str: $3->code){
            $$->code.push_back(str);
        }
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content; str += " < "; str += $3->content;
        $$->code.push_back(str);
    }
    | condition_expression '>' condition_expression {
        $$ = new C_Node();
        for(auto str: $1->code){
            $$->code.push_back(str);
        }
        for(auto str: $3->code){
            $$->code.push_back(str);
        }
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content; str += " > "; str += $3->content;
        $$->code.push_back(str);
    }

condition_expression:
    constant {
        $$ = new C_Node();
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content;
        $$->code.push_back(str);
    }
    | variable {
        $$ = new C_Node();
        if(local_variables[$1->content]==false){
            cout << "undefined variable " << $1->content;
            exit(1);
        }
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content;
        $$->code.push_back(str);
    }|function_call{
        $$ = new C_Node();
        $$->content = gen_t();
        for(auto e : func_temp){
            $$->code.push_back(e);
        }
        string str = $$->content; str += " = "; str += $1->content;
        $$->code.push_back(str);
        func_temp.clear();
    }
    | condition_expression '+' condition_expression {
        $$ = new C_Node();
        for(auto str: $1->code){
            $$->code.push_back(str);
        }
        for(auto str: $3->code){
            $$->code.push_back(str);
        }
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content; str += " + "; str += $3->content;
        $$->code.push_back(str);
    }
    | condition_expression '-' condition_expression {
        $$ = new C_Node();
        for(auto str: $1->code){
            $$->code.push_back(str);
        }
        for(auto str: $3->code){
            $$->code.push_back(str);
        }
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content; str += " - "; str += $3->content;
        $$->code.push_back(str);
    }
    | condition_expression '*' condition_expression {
        $$ = new C_Node();
        for(auto str: $1->code){
            $$->code.push_back(str);
        }
        for(auto str: $3->code){
            $$->code.push_back(str);
        }
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content; str += " * "; str += $3->content;
        $$->code.push_back(str);
    }
    | condition_expression '/' condition_expression {
        $$ = new C_Node();
        for(auto str: $1->code){
            $$->code.push_back(str);
        }
        for(auto str: $3->code){
            $$->code.push_back(str);
        }
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content; str += " / "; str += $3->content;
        $$->code.push_back(str);
    }
    | condition_expression EXP_OP condition_expression {
        $$ = new C_Node();
        for(auto str: $1->code){
            $$->code.push_back(str);
        }
        for(auto str: $3->code){
            $$->code.push_back(str);
        }
        $$->content = gen_t();
        string str = $$->content; str += " = "; str += $1->content; str += " ** "; str += $3->content;
        $$->code.push_back(str);
    }| '(' condition_expression ')' {
        $$ = $2;
    }

body:
    '{' statements '}'
    | statement

iteration_statement:
    while_loop
    | for_loop

while_loop: 
    WHILE {
        loop_start = gen_L();
        cout << loop_start << ":" << endl;
    } '(' {in_cond = true; func_temp.clear();}condition_list {in_cond = false;} ')' {
        $5->start_label = loop_start;
        $5->true_label = gen_L();
        $5->false_label = gen_L();
        genConditionList($5);
        for(auto str: $5->code)
        {
            cout << str << endl;
        }
        cout << $5->true_label << ":" << endl;
    } body {
        cout << "goto " << $5->start_label <<endl
            << $5->false_label << ":" << endl;
    }

for_loop: 
    FOR  '(' for_assign ';' {
        loop_start = gen_L();
        cout << loop_start << ":" << endl;
        in_cond = true;
        func_temp.clear();
    }
    condition_list {
        in_cond = false;
        $6->start_label = loop_start;
        $6->true_label = gen_L();
        $6->false_label = gen_L();
        genConditionList($6);
        for(auto str: $6->code)
        {
            cout << str << endl;
        }
        cout << $6->true_label << ":" << endl;
    } ';'
    for_change ')' 
    body {
        for(auto str: $9->code){
            cout << str << endl;
        }
        cout << "goto " << $6->start_label <<endl
            << $6->false_label << ":" << endl;
    }

for_assign:
    assignment_statement
    | type_specifier assignment_statement
    | /* empty */

for_change:
    variable '=' condition_expression {
        $$ = new C_Node();
        for(auto str: $3->code)
        {
            $$->code.push_back(str);
        }
        string str = $1->content; str += $1->arr; str += " = "; str += $3->content;
        $$->code.push_back(str);
        if(local_variables[$1->content]==false){
            cout << "undefined variable " << $1->content;
            exit(1);
        } 
    }
    | { $$ = new C_Node(); }

return_statement:
    RETURN expression { 
        cout << "retval = " << $2->content << endl;
        cout << "return" << endl;
    }
    | RETURN {
        cout << "return" << endl;   
    }

printf_statement:
    PRINTF '(' string_l print_parameters ')' {
        int param_num = 1;
        cout << "param" << param_num << " = " << $3->content << endl;
        for(auto str: $4->params)
        {
            cout << "param" << param_num << " = " << str << endl;
            param_num++;
        }
        cout << "call printf" << endl;
    }

string_l: STRING_LITERAL {
        $$ = new R_Node();
        cout << "t" << t_num << " = "<< (string)$1 << endl;
        $$->content = gen_t();
    }

print_parameters:
    ',' expression print_parameters {
        $$ = new P_Node();
        ($$->params).push_back($2->content);
        for(auto str: $3->params){
            ($$->params).push_back(str);
        }
    }
    | { $$ = new P_Node(); }
 
expression:
    variable {
        $$ = new R_Node();
        if(local_variables[$1->content]==false){
            cout << "undefined variable " << $1->content;
            exit(1);
        }
        cout << "t" << t_num << " = " <<  $1->content << $1->arr << endl;
        $$->content = gen_t();
    }
    | constant {
        $$ = new R_Node();
        cout << "t" << t_num << " = " << $1->content << endl;
        $$->content = gen_t();
    }
    | function_call { $$ = $1; }
    | '(' expression ')' { $$ = $2; }
    | arithmetic_expression { $$ = $1; }
    | comparison_expression { $$ = $1; }

arithmetic_expression:
    expression '+' expression {
        $$ = new R_Node();
        cout << "t" << t_num <<" = "<<$1->content <<" + "<<$3->content<<endl;
        $$->content = gen_t();
    }
    | expression '-' expression {
        $$ = new R_Node();
        cout << "t" << t_num <<" = "<<$1->content <<" - "<<$3->content<<endl;
        $$->content = gen_t();
    }
    | expression '*' expression {
        $$ = new R_Node();
        cout << "t" << t_num <<" = "<<$1->content  <<" * "<<$3->content<<endl;
        $$->content = gen_t();
    }
    | expression '/' expression {
        $$ = new R_Node();
        cout << "t" << t_num <<" = "<<$1->content <<" / "<<$3->content<<endl;
        $$->content = gen_t();
    }
    | expression EXP_OP expression {
        $$ = new R_Node();
        cout << "t" << t_num <<" = "<<$1->content  <<" ** "<<$3->content<<endl;
        $$->content = gen_t();
    }

comparison_expression:
    expression EQ_OP expression {
        $$ = new R_Node();
        cout << "t" << t_num <<" = "<<$1->content  <<" == "<<$3->content<<endl;
        $$->content = gen_t();
    }
    | expression NE_OP expression {
        $$ = new R_Node();
        cout << "t" << t_num <<" = "<<$1->content  <<" != "<<$3->content<<endl;
        $$->content = gen_t();
    }
    | expression LE_OP expression {
        $$ = new R_Node();
        cout << "t" << t_num <<" = "<<$1->content  <<" <= "<<$3->content<<endl;
        $$->content = gen_t();
    }
    | expression GE_OP expression {
        $$ = new R_Node();
        cout << "t" << t_num <<" = "<<$1->content  <<" >= "<<$3->content<<endl;
        $$->content = gen_t();
    }
    | expression '<' expression {
        $$ = new R_Node();
        cout << "t" << t_num <<" = "<<$1->content  <<" < "<<$3->content<<endl;
        $$->content = gen_t();
    }
    | expression '>' expression {
        $$ = new R_Node();
        cout << "t" << t_num <<" = "<<$1->content  <<" > "<<$3->content<<endl;
        $$->content = gen_t();
    }

function_call:
    IDENTIFIER '(' function_call_params ')' {
        int param_num = 1;
        int l = ($3->params).size();
        for(int i = l-1; i>=0; i--)
        {
            if(in_cond){
                string e = "param"; e += to_string(param_num); e += " = "; e += ($3->params)[i];
                func_temp.push_back(e);
            }else{
            cout << "param" << param_num << " = " << ($3->params)[i] << endl;}
            param_num++;
        }
        if(in_cond){
            string e = "call "; e += (string)$1;
            func_temp.push_back(e);
        }else{
        cout << "call " << (string)$1 << endl;}
        $$ = new R_Node();
        if(in_cond){
            func_temp.push_back("t" + to_string(t_num) + " = retval");
        }else{
        cout << "t" << t_num <<" = "<< "retval" << endl;}
        $$->content = gen_t();
    }

function_call_params:
    function_call_params ',' expression {
        $$ = new P_Node();
        ($$->params).push_back($3->content);
        for(auto str: $1->params){
            ($$->params).push_back(str);
        }
    }
    | expression {
        $$ = new P_Node();
        ($$->params).push_back($1->content);
    }
    | { $$ = new P_Node(); }

unary_expression: 
    IDENTIFIER INC_OP
    | IDENTIFIER DEC_OP 
    | INC_OP IDENTIFIER 
    | DEC_OP IDENTIFIER

constant: 
    INT_CONST { $$ = new R_Node(); $$->content = (string)$1; }
    | '-' INT_CONST { $$ = new R_Node(); string str = "-"; str += (string)$2;  $$->content = str; }
    | '+' INT_CONST { $$ = new R_Node(); $$->content = (string)$2; }
    | '+' FLOAT_CONST { $$ = new R_Node(); $$->content = (string)$2; }
    | FLOAT_CONST { $$ = new R_Node(); $$->content = (string)$1; }
    | '-' FLOAT_CONST { $$ = new R_Node(); string str = "-"; str += (string)$2;  $$->content = str; }
    | CHAR_CONST { $$ = new R_Node(); $$->content = (string)$1; }
    | STRING_LITERAL { $$ = new R_Node(); $$->content = (string)$1; }

%%

void yyerror(const char *s) {
    fprintf(stderr, "syntax error: line %d\n", line_number);
    exit(1);
}

int main() {
    yyparse();
    return 0;
}
