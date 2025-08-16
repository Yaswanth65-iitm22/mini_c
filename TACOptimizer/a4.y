%{
    #include <bits/stdc++.h>
    using namespace std;

    extern char* yytext;

    void yyerror(const char* s);
    int yylex(void);
    extern int ln;
    extern FILE* yyin;
    vector<pair<string, string>> TAC;
    map<string, int> labelToLine;
    vector<int> queryLines;
%}


%union{
    char* strval;
    int intval;
    struct node* nodeval;
}

%token IF GOTO PRINT READ COMP
%token <strval> LABEL ID
%token <intval> INT 
%type<strval> Expr
%start program

%%

program: TACLines;
TACLines: TACLine TACLines | ;
TACLine: Assign | UnaryAssign | ConditionalJump | UnconditionalJump | LABEL{
    string label = string($1);
    TAC.push_back({label, "label"});
    label.pop_back();
    labelToLine[label] = TAC.size();
} | IOStatement;
Assign: ID '=' Expr{
    string e = string($1) + " " + string($3);
    TAC.push_back({e, "assign"});
};
Expr: ID op ID{
    string e = string($1) + " " + string($3);
    $$ = strdup(e.c_str());
} | ID op INT{
    string e = string($1) + " " + "0";
    $$ = strdup(e.c_str());
} | INT op ID{
    string e = "0 " + string($3);
    $$ = strdup(e.c_str());
} | INT op INT{
    string e = "0 0";
    $$ = strdup(e.c_str());
} | ID{
    string e = string($1) + " 0";
    $$ = strdup(e.c_str());
} | INT{
    string e = "0 0";
    $$ = strdup(e.c_str());
};
op : '+' | '-' | '*' | '/';
UnaryAssign: ID '=' unaryOp ID{
    string e = string($1) + " " + string($4);
    TAC.push_back({e, "unary"});
};
unaryOp: '-' | '!';
ConditionalJump: IF ID COMP ID GOTO ID{
    string e = string($2) + " " + string($4) + " " + string($6);
    TAC.push_back({e, "ifgoto"});
};
UnconditionalJump: GOTO ID{
    string e = string($2);
    TAC.push_back({e, "goto"});
};
IOStatement: PRINT ID{
    string e = string($2);
    TAC.push_back({e, "print"});
} | READ ID{
    string e = string($2);
    TAC.push_back({e, "read"});
};

%%

void yyerror(const char* s){
    cerr<<s<<endl;
    exit(1);
}

int main(int argc, char* argv[]){
    yyin = fopen(argv[1], "r");
    yyparse();
    fclose(yyin);
    ifstream f(argv[2]);
    filesystem::path p(argv[2]);
    string out_file = p.filename().string();
    ofstream ofile(out_file);
    int x;
    while(f>>x){
        queryLines.push_back(x);
    }
    map<int, set<int>> Successors;
    map<int, set<int>> Predecessors;
    map<int, set<string>> IN, OUT;
    for(int i=0; i<TAC.size(); i++){
        int line_num = i+1;
        if(TAC[i].second == "ifgoto"){
            string stmt = TAC[i].first;
            stringstream ss(stmt);
            string v1, v2, v3;
            ss>>v1>>v2>>v3;
            int target = labelToLine[v3];
            Successors[line_num].insert(target);
            Predecessors[target].insert(line_num);
            if(line_num < TAC.size()){
                Successors[line_num].insert(line_num + 1);
                Predecessors[line_num + 1].insert(line_num);
            }
        }
        else if(TAC[i].second == "goto"){
            string stmt = TAC[i].first;
            int target = labelToLine[stmt];
            Successors[line_num].insert(target);
            Predecessors[target].insert(line_num);
        }
        else{
            if(line_num < TAC.size()){
                Successors[line_num].insert(line_num + 1);
                Predecessors[line_num + 1].insert(line_num);
            }
        }
    }
    /* for(auto it1 : Successors){
        cout<<it1.first<<" : ";
        for(auto it2 : it1.second){
            cout<<it2<<" ";
        }
        cout<<endl;
    } */
    /* set<int> removed;
    while(1){*/
        int lastLine = TAC.size();
        if(TAC[lastLine - 1].second == "print" || TAC[lastLine - 1].second == "read"){
            IN[lastLine].insert(TAC[lastLine - 1].first);
        }
        else if(TAC[lastLine - 1].second == "ifgoto"){
            stringstream ss(TAC[lastLine - 1].first);
            string v1, v2, v3;
            ss>>v1>>v2>>v3;
            if(v1 != "0"){
                IN[lastLine].insert(v1);
            }
            if(v2 != "0"){
                IN[lastLine].insert(v2);
            }
        }
        else if(TAC[lastLine - 1].second == "assign"){
            stringstream ss(TAC[lastLine - 1].first);
            string v1, v2, v3;
            ss>>v1>>v2>>v3;
            if(v2 != "0"){
                IN[lastLine].insert(v2);
            }
            if(v3 != "0"){
                IN[lastLine].insert(v3);
            }
        }
        else if(TAC[lastLine - 1].second == "unary"){
            stringstream ss(TAC[lastLine - 1].first);
            string v1, v2;
            ss>>v1>>v2;
            if(v2 != "0"){
                IN[lastLine].insert(v2);
            }
        }
        while(1){
        int o_1 = 0;
        int i_1 = 0;
        for(auto it : OUT){
            o_1 += it.second.size();
        }
        for(auto it : IN){
            i_1 += it.second.size();
        }
        for(auto it = Successors.rbegin(); it != Successors.rend(); it++){
        int line_num = it->first;
        int ind = line_num - 1;
        /* cout<<ind<<" : "; */
        /* cout<<TAC[ind].second<<endl; */
        for(auto it : Successors[line_num]){
            for(auto it2 : IN[it]){
                OUT[line_num].insert(it2);
            }
        }
        if(TAC[ind].second == "assign"){
            IN[line_num] = OUT[line_num];
            stringstream ss(TAC[ind].first);
            string v1, v2, v3;
            ss>>v1>>v2>>v3;
            IN[line_num].erase(v1);
            if(v2 != "0"){
                IN[line_num].insert(v2);
            }
            if(v3 != "0"){
                IN[line_num].insert(v3);
            }
        }else if(TAC[ind].second == "unary"){
            IN[line_num] = OUT[line_num];
            stringstream ss(TAC[ind].first);
            string v1, v2;
            ss>>v1>>v2;
            IN[line_num].erase(v1);
            if(v2!="0"){
                IN[line_num].insert(v2);
            }
        }else if(TAC[ind].second == "ifgoto"){
            IN[line_num] = OUT[line_num];
            stringstream ss(TAC[ind].first);
            string v1, v2, v3;
            ss>>v1>>v2>>v3;
            if(v1 != "0"){
                IN[line_num].insert(v1);
            }
            if(v2 != "0"){
                IN[line_num].insert(v2);
            }
        }else if(TAC[ind].second == "goto"){
            IN[line_num] = OUT[line_num];
        }else if(TAC[ind].second == "print"){
            IN[line_num] = OUT[line_num];
            IN[line_num].insert(TAC[ind].first);
        }else if(TAC[ind].second == "read"){
            IN[line_num] = OUT[line_num];
            IN[line_num].insert(TAC[ind].first);
        }else if(TAC[ind].second == "label"){
            IN[line_num] = OUT[line_num];
        }
    }
    int o_2 = 0;
    int i_2 = 0;
    for(auto it : OUT){
        o_2 += it.second.size();
    }
    for(auto it : IN){
        i_2 += it.second.size();
    }
    if(o_1 == o_2 && i_1 == i_2){
        break;
    }
    }
    /* bool flag = true;
    for(auto it = Successors.rbegin(); it != Successors.rend(); it++){
        int line_num = it->first;
        int ind = line_num - 1;
        if(TAC[ind].second == "assign"){
            stringstream ss(TAC[ind].first);
            string v1, v2, v3;
            ss>>v1>>v2>>v3;
            if(OUT[line_num].find(v1) == OUT[line_num].end()){
                removed.insert(line_num);
                flag = false;
            }
        }
    }
    for(auto itr : removed){
        for(auto itr2 : Predecessors[itr]){
            Successors[itr2].erase(itr);
            for(auto it3 : Successors[itr]){
                Successors[itr2].insert(it3);
            }
        }
        for(auto itr2 : Successors[itr]){
            Predecessors[itr2].erase(itr);
            for(auto it3 : Predecessors[itr]){
                Predecessors[itr2].insert(it3);
            }
        }
        Successors.erase(itr);
        Predecessors.erase(itr);
    }
    if(flag){
        break;
    }
    IN.clear();
    OUT.clear();
    } */
    for(auto it : queryLines){
        /* if(removed.find(it) != removed.end()){
            cout<<"Line removed in optimized TAC"<<endl;
            continue;
        } */
        if(OUT[it].size() == 0) ofile<<" ";
        for(auto it2 : OUT[it]){
            ofile<<it2<<" ";
        }
        ofile<<endl;
    }
    return 0;
}