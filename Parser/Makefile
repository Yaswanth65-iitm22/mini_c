CS22B036: CS22B036.l CS22B036.y
	bison -d CS22B036.y
	flex CS22B036.l
	g++ -o $@ CS22B036.tab.c lex.yy.c -lfl
