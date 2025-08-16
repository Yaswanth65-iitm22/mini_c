%{
    #include <bits/stdc++.h>
    using namespace std;

    extern char* yytext;

    void yyerror(const char* s);
    int yylex(void);
    extern int ln;
    int param_no = 1;
    int label_no = 1;
    int temp_no = 1;
    stack<set<string>> scopevars;
    stack<vector<string>> params;
    string if_label;
    stack<string> else_label;
    stack<string> end_label;
    stack<string> while_label;
    stack<string> for_label;
    vector<string> temp_exprs;
    stack<vector<string>> for_assgn_exprs;
    bool condition = false;
    bool for_assgn = false;
    struct node{
        struct node* left;
        struct node* right;
        struct node* parent;
        char* val;
        char* label;
        vector<string> exprs;
        bool xnot;
        bool to_print;
    };
    struct node* tree;

    struct node* left_node(struct node* n){
        if(n->left == NULL) return n;
        return left_node(n->left);
    }

    vector<struct node*> c_nodes;

    void traverse(struct node* n){
        if(n == NULL) return;
        traverse(n->left);
        traverse(n->right);
        if(n->left == NULL && n->right == NULL){
            c_nodes.push_back(n);
            n->label = strdup(("L" + to_string(label_no++)).c_str());
        }
    }
    string true_label(struct node* n);
    string false_label(struct node* n);
    string true_label(struct node* n){
        if(n->parent == NULL) return if_label;
        struct node* p = n->parent;
        if(p->left == n){
            if(strcmp(p->val, "AND") == 0){
                return left_node(p->right)->label;
            }
        }
        if(p->val == "NOT") return false_label(p);
        return true_label(p);
    }
    string false_label(struct node* n){
        if(n->parent == NULL) return else_label.top();
        struct node* p = n->parent;
        if(p->left == n){
            if(strcmp(p->val, "OR") == 0){
                return left_node(p->right)->label;
            }
        }
        if(p->val == "NOT") return true_label(p);
        return false_label(p);
    }
%}
%left OR
%left AND
%right '!'
%left '+' '-'
%left '*' '/'
%right '^'


%union{
    char* strval;
    int intval;
    struct node* nodeval;
}


%token<strval> NAME TYPE COND STRING_INP CHAR
%token<intval> NUM
%token IF ELSE FOR WHILE RETURN COMMENT

%type<strval> identifier expr
%type<strval> funccall
%type<nodeval> cond conds

%start program

%%
program: {
    if(scopevars.empty()){
        scopevars.push(set<string>());
    }
}parts
parts: |   gdecl ';' program
    |   func program

func:   TYPE NAME '('
{
    string name = $2;
    name += ":";
    cout<<name<<endl;
    param_no = 1;
    set<string> s;
    s = scopevars.top();
    
    scopevars.push(s);

}  args ')' '{' body '}'{
    scopevars.pop();
}
args: 
    |   singlearg
    |   singlearg ',' args
singlearg: TYPE NAME {
    scopevars.top().insert($2);
    string var = $2;
    cout<<var + "=" + "param" + to_string(param_no++)<<endl;
}
    |   TYPE NAME '['']'{
        scopevars.top().insert($2);
        string var = $2;
        cout<<var + "=" + "param" + to_string(param_no++)<<endl;
    }
    |  TYPE NAME '[' expr ']'{
        scopevars.top().insert($2);
        string var = $2;
        cout<<var + "=" + "param" + to_string(param_no++)<<endl;
    }

body: line {};
    |   body line {};

line: decl ';' | assgn ';' | funccall ';' | if {
    cout<<else_label.top()<<":"<<endl;
    else_label.pop();
    end_label.pop();
}|ifelse | for | while | return ';' {cout<<"return"<<endl;}| COMMENT

decl: TYPE names ;

gdecl: TYPE gnames;

names: NAME{
    scopevars.top().insert($1);
}
    |   NAME ',' {
        scopevars.top().insert($1);
    } names
    | d_assgn
    | d_assgn ',' names
    | NAME '[' expr ']'{
        scopevars.top().insert($1);
    }

g_assgn: identifier '='{
    if(scopevars.empty()){
        scopevars.push(set<string>());
    }
    scopevars.top().insert($1);
    cout<<"global " + string($1)<<endl;
} expr {
    string e = string($1) + "=" + string($4);
    cout<<e<<endl;
}
d_assgn: identifier '=' {
    scopevars.top().insert($1);
}expr {
    string e = string($1) + "=" + string($4);
    if(for_assgn){
        temp_exprs.push_back(e);
    }else{
        cout<<e<<endl;
    }
}

gnames: NAME {cout<<"global " + string($1)<<endl;
    if(scopevars.empty()){
        scopevars.push(set<string>());
    }
    scopevars.top().insert($1);
    }
    |   NAME ','{
        cout<<"global " + string($1)<<endl;
        if(scopevars.empty()){
            scopevars.push(set<string>());
        }
        scopevars.top().insert($1);
    } gnames
    | g_assgn
    | g_assgn ',' gnames
    | NAME '[' expr ']'{
        cout<<"global " + string($1)<<endl;
        if(scopevars.empty()){
            scopevars.push(set<string>());
        }
        scopevars.top().insert($1);
    }

expr: identifier {
    // cout<<"scope_stack_size="<<scopevars.size()<<endl;
    if(scopevars.top().find($1) == scopevars.top().end()){
        string e = "undefined variable " + string($1);
        yyerror(e.c_str());
    }
    string e = "t" + to_string(temp_no++) + "=" + string($1);
    if(condition || for_assgn){
        temp_exprs.push_back(e);
    }else{
        cout<<e<<endl;
    }
    $$=strdup((string("t") + to_string(temp_no-1)).c_str());
    }
    | '(' expr ')' {$$ = strdup($2);}
    |   funccall {
        string e = "call " + string($1) + "\n" + "t" + to_string(temp_no++) + "= retval";
        if(condition || for_assgn){
            temp_exprs.push_back(e);
        }else{
            cout<<e<<endl;
        }
        $$ = strdup((string("t") + to_string(temp_no-1)).c_str());
    }
    |   expr '+' expr{string e = "t" + to_string(temp_no++) + "=" + string($1) + "+" + string($3);
        if(condition || for_assgn){
            temp_exprs.push_back(e);
        }else{
            cout<<e<<endl;
        }
     $$ = strdup((string("t") + to_string(temp_no-1)).c_str());}
    |   expr '-' expr{
        string e = "t" + to_string(temp_no++) + "=" + string($1) + "-" + string($3);
        if(condition || for_assgn){
            temp_exprs.push_back(e);
        }else{
            cout<<e<<endl;
        }
        $$ = strdup((string("t") + to_string(temp_no-1)).c_str());
        }
    |   expr '*' expr{
        string e = "t" + to_string(temp_no++) + "=" + string($1) + "*" + string($3);
        if(condition || for_assgn){
            temp_exprs.push_back(e);
        }else{
            cout<<e<<endl;
        }
        $$ = strdup((string("t") + to_string(temp_no-1)).c_str());
    }
    |   expr '/' expr{
        string e = "t" + to_string(temp_no++) + "=" + string($1) + "/" + string($3);
        if(condition || for_assgn){
            temp_exprs.push_back(e);
        }else{
            cout<<e<<endl;
        }
        $$ = strdup((string("t") + to_string(temp_no-1)).c_str());
    }
    |   expr '^' expr{
        string e = "t" + to_string(temp_no++) + "=" + string($1) + "**" + string($3);
        if(condition || for_assgn){
            temp_exprs.push_back(e);
        }else{
            cout<<e<<endl;
        }
        $$ = strdup((string("t") + to_string(temp_no-1)).c_str());
    }
    | NUM {
        string e = "t" + to_string(temp_no++) + "=" + to_string($1);
        if(condition || for_assgn){
            temp_exprs.push_back(e);
        }else{
            cout<<e<<endl;
        }
         $$ = strdup((string("t") + to_string(temp_no-1)).c_str());}
    | STRING_INP {
        string e = "t" + to_string(temp_no++) + "=" + string($1);
        if(condition || for_assgn){
            temp_exprs.push_back(e);
        }else{
            cout<<e<<endl;
        }
        $$ = strdup((string("t") + to_string(temp_no-1)).c_str());}
    | CHAR {
        string e = "t" + to_string(temp_no++) + "=" + string($1);
        if(condition || for_assgn){
            temp_exprs.push_back(e);
        }else{
            cout<<e<<endl;
        }
        $$ = strdup((string("t") + to_string(temp_no-1)).c_str());}

assgn: NAME '='{
    if(scopevars.top().find($1) == scopevars.top().end()){
        string e = "undefined variable " + string($1);
        yyerror(e.c_str());
    }
} expr {
    string e = string($1) + "=" + string($4);
    if(for_assgn){
        temp_exprs.push_back(e);
    }else{
        cout<<e<<endl;
    }
} | NAME '[' expr ']' '=' expr {
    string e = string($1) + "[" + string($3) + "]" + "=" + string($6);
    if(for_assgn){
        temp_exprs.push_back(e);
    }else{
        cout<<e<<endl;
    }
}
identifier: NAME {
    $$ = $1;
    }

funccall: NAME '(' {
    params.push(vector<string>());
}params ')'{
    vector<string> paramvals = params.top();
    params.pop();
    for(int i=0; i<paramvals.size(); i++){
        cout<<"param"<<i+1<<"="<<paramvals[i]<<endl;
    }
} 
params: 
    |   expr {
        string temp = $1;
        if(temp[0] == 't'){
            params.top().push_back($1);
        }else{
            string tx = "t" + to_string(temp_no++);
            cout<<tx<<"="<<temp<<endl;
            params.top().push_back(tx);
        }
        }
    |   expr ',' {
        string temp = $1;
        if(temp[0] == 't'){
            params.top().push_back($1);
        }else{
            string tx = "t" + to_string(temp_no++);
            cout<<tx<<"="<<temp<<endl;
            params.top().push_back(tx);
        }
        } params

if : IF '('{
    condition = true;
    if_label = "L" + to_string(label_no++);
    else_label.push("L" + to_string(label_no++));
} conds {
    tree = $4;
    condition = false;
    c_nodes.clear();
    traverse(tree);
    for(int i=0; i<c_nodes.size(); i++){
        cout<<c_nodes[i]->label<<":"<<endl;
        for(int j=0; j<c_nodes[i]->exprs.size(); j++){
            cout<<c_nodes[i]->exprs[j]<<endl;
        }
        // if(!c_nodes[i]->xnot){
            cout<<"if ("<<c_nodes[i]->val<<") goto "<<true_label(c_nodes[i])<<endl;
            cout<<"goto "<<false_label(c_nodes[i])<<endl;
        // }
        // else{
        //     cout<<"if ("<<c_nodes[i]->val<<") goto "<<false_label(c_nodes[i])<<endl;
        //     cout<<"goto "<<true_label(c_nodes[i])<<endl;
        // }
    }
    cout<<if_label<<":"<<endl;
    end_label.push("L" + to_string(label_no++));
}')' statement 
ifelse: if ELSE {
    cout<<"goto "<<end_label.top()<<endl;
    cout<<else_label.top()<<":"<<endl;
    else_label.pop();
} statement {
    cout<<end_label.top()<<":"<<endl;
    end_label.pop();
}

cond: expr COND expr{
    string e = "t" + to_string(temp_no++) + "=" + string($1) + string($2) + string($3);
    struct node* n = new struct node;
    n->left = NULL;
    n->right = NULL;
    n->val = strdup((string("t") + to_string(temp_no-1)).c_str());
    n->parent = NULL;
    n->xnot = false;
    n->to_print = true;
    n->exprs = temp_exprs;
    n->exprs.push_back(e);
    temp_exprs.clear();
    $$ = n;
} | expr {
    struct node* n = new struct node;
    n->left = NULL;
    n->right = NULL;
    n->val = strdup($1);
    n->parent = NULL;
    n->xnot = false;
    n->to_print = false;
    n->exprs = temp_exprs;
    temp_exprs.clear();
    $$ = n;
}
| '!' cond{
    struct node* n = new struct node;
    n->val = strdup(("NOT"));
    n->left = $2;
    n->to_print = true;
    ($2)->parent = n;
    // n->exprs.push_back("t" + to_string(temp_no++) + "= not " + n->val);
    // n->val = strdup((string("t") + to_string(temp_no-1)).c_str());
    // n->xnot = !n->xnot;
    $$ = n;
}|'(' conds ')'{
    $$ = $2;
}
conds : conds AND  conds{
    struct node* n = new struct node;
    n->left = $1;
    n->right = $3;
    n->val = strdup("AND");
    n->parent = NULL;
    n->xnot = false;
    n->to_print = true;
    ($1)->parent = n;
    ($3)->parent = n;
    $$ = n;
}| conds OR conds{
    struct node* n = new struct node;
    n->left = $1;
    n->right = $3;
    n->val = strdup("OR");
    n->parent = NULL;
    n->xnot = false;
    n->to_print = true;
    ($1)->parent = n;
    ($3)->parent = n;
    $$ = n;
}| cond{
    $$ = $1;
}


for: FOR '(' fordecl ';'{
    condition = true;
    for_label.push("L" + to_string(label_no++));
    if_label = "L" + to_string(label_no++);
    else_label.push("L" + to_string(label_no++));
    cout<<for_label.top()<<":"<<endl;
} cond {
    tree = $6;
    condition = false;
    c_nodes.clear();
    traverse(tree);
    for(int i=0; i<c_nodes.size(); i++){
        cout<<c_nodes[i]->label<<":"<<endl;
        for(int j=0; j<c_nodes[i]->exprs.size(); j++){
            cout<<c_nodes[i]->exprs[j]<<endl;
        }
        cout<<"if ("<<c_nodes[i]->val<<") goto "<<true_label(c_nodes[i])<<endl;
        cout<<"goto "<<false_label(c_nodes[i])<<endl;
    }
    cout<<if_label<<":"<<endl;
}';' {
    for_assgn = true;
}assgn {
    for_assgn = false;
    for_assgn_exprs.push(temp_exprs);
    temp_exprs.clear();
}')' statement {
    vector<string> to_print = for_assgn_exprs.top();
    for_assgn_exprs.pop();
    for(int i=0; i<to_print.size(); i++){
        cout<<to_print[i]<<endl;
    }
    cout<<"goto "<<for_label.top()<<endl;
    for_label.pop();
    cout<<else_label.top()<<":"<<endl;
    else_label.pop();
}
fordecl:
    |   assgn
    |   decl

while: WHILE '('{
    condition = true;
    while_label.push("L" + to_string(label_no++));
    if_label = "L" + to_string(label_no++);
    else_label.push("L" + to_string(label_no++));
    cout<<while_label.top()<<":"<<endl;
} conds ')'{
    tree = $4;
    condition = false;
    c_nodes.clear();
    traverse(tree);
    for(int i=0; i<c_nodes.size(); i++){
        cout<<c_nodes[i]->label<<":"<<endl;
        for(int j=0; j<c_nodes[i]->exprs.size(); j++){
            cout<<c_nodes[i]->exprs[j]<<endl;
        }
        cout<<"if ("<<c_nodes[i]->val<<") goto "<<true_label(c_nodes[i])<<endl;
        cout<<"goto "<<false_label(c_nodes[i])<<endl;
    }
    cout<<if_label<<":"<<endl;
} statement {
    cout<<"goto "<<while_label.top()<<endl;
    while_label.pop();
    cout<<else_label.top()<<":"<<endl;
    else_label.pop();
}

statement: line
    |   '{' body '}'

return: RETURN
    /* | RETURN expr { cout<<"retval="<<$2<<endl; } */
    | RETURN {
        condition = true;
        if_label = "L" + to_string(label_no++);
        else_label.push("L" + to_string(label_no++));
    }conds {
        condition = false;
        if(!(($3)->to_print)){
            for(int i=0; i<($3)->exprs.size(); i++){
                cout<<($3)->exprs[i]<<endl;
            }
            cout<<"retval="<<($3)->val<<endl;
        }else
        {tree = $3;
        c_nodes.clear();
        traverse(tree);
        for(int i=0; i<c_nodes.size(); i++){
            cout<<c_nodes[i]->label<<":"<<endl;
            for(int j=0; j<c_nodes[i]->exprs.size(); j++){
                cout<<c_nodes[i]->exprs[j]<<endl;
            }
            cout<<"if ("<<c_nodes[i]->val<<") goto "<<true_label(c_nodes[i])<<endl;
            cout<<"goto "<<false_label(c_nodes[i])<<endl;
        }
        cout<<if_label<<":"<<endl;
        end_label.push("L" + to_string(label_no++));
        cout<<"retval=1"<<endl;
        cout<<"goto "<<end_label.top()<<endl;
        cout<<else_label.top()<<":"<<endl;
        else_label.pop();
        cout<<"retval=0"<<endl;
        cout<<end_label.top()<<":"<<endl;
        end_label.pop();}
        // cout<<"return"<<endl;
    }

%%

void yyerror(const char* s){
    cerr<<s<<endl;
    exit(1);
}

int main(){
    yyparse();
    return 0;
}