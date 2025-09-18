%{
  #include <stdio.h>
  #include <stdlib.h>
  #include <string.h>
  #include "generador/generador.h"
  
  extern int yylex(void);
  void yyerror(const char *s);
%}

%union {
  double     num;
  char*      str;
  char       temp[32];    // Para guardar temporales
  char       ch;
  int        b;
  struct {
    char* etq_true;
    char* etq_false;
    char* etq_end;
  } t_if;
}

%token <num> NUMBER
%token <str> STRING ID
%token <ch> CHAR
%token  INTEGER FLOAT TP_STRING BOOLEAN TP_CHAR
%token <b> TRUE FALSE
%token PRINT IF ELSE

%left '+' '-'
%left '*' '/'
%right UMINUS
%nonassoc LOWER_THAN_ELSE
%nonassoc ELSE

%type <temp> expr
%type <t_if> ETQ_IF

%start program

%%

program
  : lines
  ;

lines
  : /* vacío */
  | lines line
  ;

line
  : expr ';'                  { /* La expresión ya generó su código */ }
  | PRINT '(' expr ')' ';'    { addPrint($3); }
  | INTEGER ID '=' expr ';'   { addDeclaration("int", $2, $4); }
  | FLOAT ID '=' expr ';'     { addDeclaration("float", $2, $4); }
  | TP_STRING ID '=' expr ';' { addDeclaration("String", $2, $4); }
  | BOOLEAN ID '=' expr ';'   { addDeclaration("boolean", $2, $4); }
  | TP_CHAR ID '=' expr ';'   { addDeclaration("char", $2, $4); }
  | ID '=' expr ';'           { addAssign($1, $3); }
  | SEN_IF                    { /* La sentencia if genera su propio codigo */ }
  ;

SEN_IF
  : IF '(' expr ')' ETQ_IF { 
        addIf($3, "==", "true", $5.etq_true);
        addGoto($5.etq_false);
        addLabel($5.etq_true); } '{' lines '}' { addGoto($5.etq_end);
                                                 addLabel($5.etq_false);} PARTE_ELSE { addLabel($5.etq_end); }
  ;

PARTE_ELSE
  : ELSE '{' lines '}' { /* Las sentencias generan su propio codigo */ }
  |                    { /* No viene else */ }
  ;

ETQ_IF
  : { $$.etq_true = newLabel();
      $$.etq_false = newLabel();
      $$.etq_end = newLabel(); }
  ;

/* Esquema de traducción para expresiones */
expr
  : expr '+' expr {
      // Generar nuevo temporal para el resultado
      char* temp_resultado = newTemp();
      
      // Generar instrucción de suma
      addExpression(temp_resultado, $1, "+", $3);
      
      // Sintetizar el resultado
      strcpy($$, temp_resultado);
  }
  
  | expr '-' expr {
      char* temp_resultado = newTemp();
      addExpression(temp_resultado, $1, "-", $3);
      strcpy($$, temp_resultado);
  }
  
  | expr '*' expr {
      char* temp_resultado = newTemp();
      addExpression(temp_resultado, $1, "*", $3);
      strcpy($$, temp_resultado);
  }
  
  | expr '/' expr {
      char* temp_resultado = newTemp();
      addExpression(temp_resultado, $1, "/", $3);
      strcpy($$, temp_resultado);
  }
  
  | '-' expr %prec UMINUS {
      char* temp_resultado = newTemp();
      addExpression(temp_resultado, "0", "-", $2);  // 0 - expr
      strcpy($$, temp_resultado);
  }
  
  | '(' expr ')' {
      strcpy($$, $2);  // Solo pasar el temporal
  }
  
  | NUMBER {
      // Generar temporal y cargar el número
      char* temp = newTemp();
      char num_str[32];
      
      // Convertir número a string
      if ((int)$1 == $1) {
          snprintf(num_str, sizeof(num_str), "%d", (int)$1);
      } else {
          snprintf(num_str, sizeof(num_str), "%.2f", $1);
      }
      
      // Generar asignación: t1 = 42
      addAssign(temp, num_str);
      strcpy($$, temp);
  }
  
  | ID {
      // Generar temporal y cargar la variable
      char* temp = newTemp();
      addAssign(temp, $1);  // t1 = x
      strcpy($$, temp);
  }
  
  | TRUE {
      char* temp = newTemp();
      addAssign(temp, "1");
      strcpy($$, temp);
  }
  
  | FALSE {
      char* temp = newTemp();
      addAssign(temp, "0");
      strcpy($$, temp);
  }
  ;

%%

void yyerror(const char *s) {
  fprintf(stderr, "Error: %s\n", s);
}
