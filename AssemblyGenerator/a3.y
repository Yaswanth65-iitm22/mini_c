%{
    #include <bits/stdc++.h>
    using namespace std;

    extern char* yytext;

    void yyerror(const char* s);
    int yylex(void);
    extern int ln;
    vector<pair<string, int>> bss;
    vector<string> dataSection;
    map<string, vector<string>> text;
    stack<map<string, int>> symTable;
    map<string, set<string>> local_arrs;
    set<string> global_arrs;
    int temp = 0;
    int param_no = 0;
    int sz = 0;
    string funcName ;
    int funcAdd;
    map<string, string> type;
    stack<string> params;
    vector<string> funcs;
%}

%union{
    char* strval;
    int intval;
}

%token <strval> ID COND STRING CHAR LABEL PARAM RETVAL
%token <intval> INT
%token IF GOTO RETURN CALL GLOBAL GLOBAL_STR
%start program
%type<strval> expr
%%

program : {
    symTable.push(map<string, int>());
}stmts;
stmts : stmt stmts | stmt;
stmt : LABEL{
    text[funcName].push_back("." + string($1));
} | if | goto | retval_assign | assign | func_call | func_def | global_decl| func_def_assign| func_assign| char_arr_decl;
global_decl : GLOBAL ID{
    bss.push_back({string($2), 4});
    symTable.top().insert({string($2), 0});
}| GLOBAL ID '[' ID ']'
| GLOBAL_STR ID ID{
    bss.push_back({string($2), sz});
    symTable.top().insert({string($2), 0});
    global_arrs.insert(string($2));
};
char_arr_decl : ID ID{
    int mod_sz = 4*ceil((float)sz/4);
    funcAdd -= mod_sz;
    local_arrs[funcName].insert(string($1));
    symTable.top().insert({string($1), funcAdd});
};
func_def : ID ':'{
    funcName = string($1);
    funcAdd = 0;
    funcs.push_back(funcName);
    map<string, int> temp = symTable.top();
    symTable.push(temp);
}stmts RETURN{
    text[funcName].insert(text[funcName].begin(),"\tsub\t\t$" + to_string(-funcAdd) + ", %esp");
    param_no = 0;
    funcName = "";
    symTable.pop();
};
if : IF '(' ID ')' GOTO ID{
    string x1 = text[funcName].back();
    text[funcName].pop_back();
    text[funcName].back() = text[funcName].back() + "\t." + string($6);
};
goto : GOTO ID{
    text[funcName].push_back("\tjmp\t\t."+string($2));
}; 
func_call : CALL ID{
    while(!params.empty()){
        text[funcName].push_back(params.top());
        params.pop();
    }
    text[funcName].push_back("\tcall\t"+string($2));
    text[funcName].push_back("\taddl\t$"+to_string(4*param_no)+", %esp");
    param_no = 0;
};
func_assign : PARAM '=' ID{
    if(type[string($3)].find("string") != string::npos){
        params.push("\tpushl\t%eax");
        params.push("\tmovl\t$temp"+type[string($3)].substr(6, type[string($3)].length() - 6)+", %eax");
    }else{
        params.push("\tpushl\t"+to_string(symTable.top()[string($3)])+"(%ebp)");
    }
    param_no++;
};
func_def_assign : ID '=' PARAM{
    symTable.top().insert({string($1), 8 + 4*param_no});
    param_no++;
};
assign : ID '=' expr{
    if(symTable.top().find(string($1)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($1), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
    }
    if(text[funcName].back() == "string"){
        type[$1] = "string" + to_string(dataSection.size() - 1);
        text[funcName].pop_back();
    }else if(text[funcName].back() == "char"){
        type[$1] = "char";
        text[funcName].pop_back();
        text[funcName].push_back("\tmovb\t%dl , "+to_string(symTable.top()[string($1)])+"(%ebp)");
    }else{
    if(symTable.top()[string($1)] == 0)
        text[funcName].push_back("\tmovl\t%eax, "+string($1));
    else
        text[funcName].push_back("\tmovl\t%eax, "+to_string(symTable.top()[string($1)])+"(%ebp)");}
}| ID '[' ID ']' '=' ID{
    text[funcName].push_back("\tmovb\t" + to_string(symTable.top()[string($6)]) + "(%ebp), %dl ");
    // text[funcName].push_back("\tmovl\t" + to_string(symTable.top()[string($1)]) + "(%ebp), %ebx");
    text[funcName].push_back("\tmovl\t" + to_string(symTable.top()[string($3)]) + "(%ebp), %ebx");
    if(local_arrs[funcName].find(string($1)) == local_arrs[funcName].end()){
        text[funcName].push_back("\tmovl\t$" + string($1) + ", %ecx");
        text[funcName].push_back("\taddl\t%ebx, %ecx");
        text[funcName].push_back("\tmovb\t%dl, (%ecx)");
    }else
    text[funcName].push_back("\tmovb\t%dl ," + to_string(symTable.top()[string($1)]) + "(%ebp,%ebx)");
    // text[funcName].push_back("\taddl\t%ecx, %ebx");
    // text[funcName].push_back("\tmovb\t%dl , (%ebx)");
};
retval_assign : RETVAL '=' expr{
    // text[funcName].push_back("\tmovl\t"+ to_string(funcAdd) + "(%ebp), %eax");
};
expr : ID '+' ID{
    if(symTable.top().find(string($1)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($1), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
        
    }
    if(symTable.top().find(string($3)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($3), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
        
    }
    if(symTable.top()[string($1)] !=0)

    text[funcName].push_back("\tmovl\t"+to_string(symTable.top()[string($1)])+"(%ebp), %eax");
    else 
    text[funcName].push_back("\tmovl\t"+ string($1) +", %eax");
    if(symTable.top()[string($3)] !=0)
    text[funcName].push_back("\taddl\t"+to_string(symTable.top()[string($3)])+"(%ebp), %eax");
    else
    text[funcName].push_back("\taddl\t"+ string($3) +", %eax");
} | ID '-' ID{
    if(symTable.top().find(string($1)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($1), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
        
    }
    if(symTable.top().find(string($3)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($3), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
        
    }
    if(symTable.top()[string($1)] !=0)
    text[funcName].push_back("\tmovl\t"+to_string(symTable.top()[string($1)])+"(%ebp), %eax");
    else
    text[funcName].push_back("\tmovl\t"+ string($1) +", %eax");
    if(symTable.top()[string($3)] !=0)
    text[funcName].push_back("\tsubl\t"+to_string(symTable.top()[string($3)])+"(%ebp), %eax");
    else
    text[funcName].push_back("\tsubl\t"+ string($3) +", %eax");
} | ID '*' ID{
    if(symTable.top().find(string($1)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($1), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
        
    }
    if(symTable.top().find(string($3)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($3), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
        
    }
    if(symTable.top()[string($1)] !=0)
    text[funcName].push_back("\tmovl\t"+to_string(symTable.top()[string($1)])+"(%ebp), %eax");
    else
    text[funcName].push_back("\tmovl\t"+ string($1) +", %eax");
    if(symTable.top()[string($3)] !=0)
    text[funcName].push_back("\timull\t"+to_string(symTable.top()[string($3)])+"(%ebp), %eax");
    else
    text[funcName].push_back("\timull\t"+ string($3) +", %eax");
} | ID '/' ID{
    if(symTable.top().find(string($1)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($1), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
        
    }
    if(symTable.top().find(string($3)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($3), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
        
    }
    if(symTable.top()[string($1)] !=0)
    text[funcName].push_back("\tmovl\t"+to_string(symTable.top()[string($1)])+"(%ebp), %eax");
    else
    text[funcName].push_back("\tmovl\t"+ string($1) +", %eax");
    if(symTable.top()[string($3)] !=0)
    text[funcName].push_back("\tmovl\t"+to_string(symTable.top()[string($3)])+"(%ebp), %ebx");
    else
    text[funcName].push_back("\tmovl\t"+ string($3) +", %ebx");
    text[funcName].push_back("\tcltd");
    text[funcName].push_back("\tidivl\t%ebx");
} | ID COND ID{
    if(symTable.top().find(string($1)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($1), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
        
    }
    if(symTable.top().find(string($3)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($3), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
        
    }
    if(symTable.top()[string($1)] !=0)
    text[funcName].push_back("\tmovl\t"+to_string(symTable.top()[string($1)])+"(%ebp), %eax");
    else
    text[funcName].push_back("\tmovl\t"+ string($1) +", %eax");
    if(symTable.top()[string($3)] !=0)
    text[funcName].push_back("\tcmpl\t"+to_string(symTable.top()[string($3)])+"(%ebp), %eax");
    else
    text[funcName].push_back("\tcmpl\t"+ string($3) +", %eax");
    if(string($2) == "<="){
        text[funcName].push_back("\tjle\t");
    }else if(string($2) == "=="){
        text[funcName].push_back("\tje\t");
    }else if(string($2) == ">="){
        text[funcName].push_back("\tjge\t");
    }else if(string($2) == "<"){
        text[funcName].push_back("\tjl\t");
    }else if(string($2) == ">"){
        text[funcName].push_back("\tjg\t");
    }else if(string($2) == "!="){
        text[funcName].push_back("\tjne\t");
    }
} | '-' INT{
    text[funcName].push_back("\tmovl\t$" + to_string(-$2) + ", %eax");
}| '-' ID {
    if(symTable.top().find(string($2)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($2), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
        
    }
    if(symTable.top()[string($2)] !=0)
    text[funcName].push_back("\tmovl\t"+to_string(symTable.top()[string($2)])+"(%ebp), %eax");
    else
    text[funcName].push_back("\tmovl\t"+ string($2) +", %eax");
    text[funcName].push_back("\tnegl\t%eax");
}
|INT{
    sz = $1;
    text[funcName].push_back("\tmovl\t$" + to_string($1) + ", %eax");
}|ID{
    if(symTable.top().find(string($1)) == symTable.top().end()){
        funcAdd -= 4;
        symTable.top().insert({string($1), funcAdd});
        // text[funcName].push_back("\tsub\t\t$" + to_string(4) + ", %esp");
    }
    // cout<<string($1)<<" "<<symTable.top()[string($1)]<<endl;
    if(local_arrs[funcName].find(string($1)) == local_arrs[funcName].end()){
        if(symTable.top()[string($1)] !=0)
            text[funcName].push_back("\tmovl\t"+to_string(symTable.top()[string($1)])+"(%ebp), %eax");
         else if(global_arrs.find(string($1)) == global_arrs.end()){
            text[funcName].push_back("\tmovl\t"+ string($1) +", %eax");
         }else{
            text[funcName].push_back("\tmovl\t$"+ string($1) +", %eax");
         }
            
    }else{
        if(symTable.top()[string($1)] !=0)
            text[funcName].push_back("\tleal\t"+to_string(symTable.top()[string($1)])+"(%ebp), %eax");
        else
            text[funcName].push_back("\tmovl\t$"+ string($1) +", %eax");
    }
    $$ = $1;
}| ID '[' ID ']'{
    text[funcName].push_back("\tmovl\t" + to_string(symTable.top()[string($3)]) + "(%ebp), %eax");
    // text[funcName].push_back("\taddl\t" + to_string(symTable.top()[string($3)]) + "(%ebp), %eax");
    if(local_arrs[funcName].find(string($1))==local_arrs[funcName].end()){
        text[funcName].push_back("\tmovl\t$" + string($1) + ", %ecx");
        text[funcName].push_back("\taddl\t%ecx, %eax");
        text[funcName].push_back("\tmovb\t0(%eax), %dl");
    }
    else
    text[funcName].push_back("\tmovb\t " + to_string(symTable.top()[string($1)]) + "(%ebp,%eax), %dl ");
    text[funcName].push_back("char");
}| CHAR{
    if(string($1) == "'\\0'")
        text[funcName].push_back("\tmovb\t$0, %dl ");
    else
        text[funcName].push_back("\tmovb\t$"+string($1)+", %dl ");
    text[funcName].push_back("char");
} | STRING{
    dataSection.push_back(string($1));
    text[funcName].push_back("string");
}|RETVAL;

%%

void yyerror(const char* s){
    cerr<<"syntax error"<<endl;
    exit(1);
}

int main(){
    yyparse();
    cout<<"\t.bss"<<endl;
    for(auto it : bss){
        cout<<it.first<<":\t.space "<<it.second<<endl;
    }
    cout<<"\t.data"<<endl;
    for(auto it : dataSection){

        cout<<"temp"<<temp++<<":\t.asciz "<<it<<endl;
    }
    cout<<"\t.text"<<endl;
    for(auto it : text){
        if(it.first != "")
        cout<<"\t.globl "<<it.first<<endl;
    }
    for(auto f: funcs){
        cout<<f<<":"<<endl;
        cout<<"\tpushl\t%ebp"<<endl;
        cout<<"\tmovl\t%esp, %ebp"<<endl;
        for(auto it2 : text[f]){
            cout<<it2<<endl;
        }
        cout<<"\tleave"<<endl;
        cout<<"\tret"<<endl;
    }
    return 0;
}