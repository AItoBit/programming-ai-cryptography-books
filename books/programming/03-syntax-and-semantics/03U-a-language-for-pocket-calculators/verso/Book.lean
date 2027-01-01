import VersoManual

open Verso.Genre Manual

#doc (Manual) "A Language for Pocket Calculators" =>
%%%
authors := ["AItoBit"]
%%%

03U · Build a tokenizer, parser and evaluator. Make precedence visible in the syntax tree before calculating with it.

# Two nearly identical expressions

Enter `2+3*4` and a calculator should return 14. Add parentheses around the first two numbers and it should return 20. An interpreter must explain where the change happens. Neither string tells you literally which operation to run first. A grammar supplies the missing structure.

We will implement a language of nonnegative decimal integers, addition, multiplication and parentheses. The Python implementation uses one regular expression for the lexer and a recursive-descent parser for syntax. A separate Lean model executes the same token-level structure. You should know functions, loops and basic recursion. We introduce trees when we need to represent a decision about grouping.

# Chapter 1 · Read the whole input

A token is a meaningful piece of input. Our lexer recognizes one or more ASCII digits, a single operator or parenthesis, or a run of ASCII spaces, tabs and line breaks. Each meaningful token keeps the zero-based character position where it begins. Whitespace is consumed but leaves no token. A final sentinel records the input length.

Match the regular expression at the current character and only there. A search for the next match could skip an unknown character. That would let 2%3 turn into two adjacent numbers, with the original mistake obscured. A match must either consume characters or report an error. Every alternative in this pattern consumes at least one character. A literal can have at most nine digits, a program can contain at most 400 tokens, and nesting is limited to 64 levels.

The lexer does not decide precedence. It reports the same three operator categories whether they occur inside or outside parentheses. This separation lets you test character offsets without running arithmetic. It also avoids using an implicit Unicode digit policy. If you want that feature, decide which characters are legal and how you will normalize them before changing the lexer.

## Lab 1 · Find the first unrecognized character

Tokenize the string 12, space, plus, tab, 2. Record the offsets. Then replace the final digit with the Arabic-Indic digit three. What should a lexer restricted to ASCII do?

Solution. The number 12 starts at zero, plus at three, and 2 at five. The sentinel is at six. The alternative spelling at offset five is rejected under the ASCII grammar. The position test in the Python suite checks both observations. Lean represents the output of successful tokenization using its Token type. It reasons about the token parser, not the character-matching engine or error offsets.

# Chapter 2 · Give each operator a level

An expression is a term followed by zero or more plus and term pairs. A term is a factor followed by zero or more times and factor pairs. A factor is a literal or an entire expression surrounded by parentheses. The separation between expression and term implements multiplication precedence.

Each parser returned result has a tree and the unconsumed suffix, encoded by an index in Python and by a list in Lean. Begin by parsing the left operand. If another operator of the current level follows, parse the full right operand at the next level down and create a new tree containing the old accumulator. That repeated replacement makes the resulting operators left associative. A factor starting with an opening parenthesis asks the expression parser to run again. When the nested expression finishes, the factor must find the closing parenthesis.

The top-level parser accepts a tree only if all tokens are consumed. Otherwise a formula such as 2(3) would look like a valid prefix, with the second factor ignored. This language does not have implicit multiplication. A trailing close parenthesis at top level is an error, while a close parenthesis inside a factor is consumed by that factor.

## Lab 2 · Predict each tree

For `2+3*4` and `(2+3)*4`, write the two prefix trees. Then trace the result for 1+2+3 and explain whether the associativity is visible in the integer answer.

Solution. The trees are `(+ 2 (* 3 4))` and `(* (+ 2 3) 4)`, giving 14 and 20. For the third expression the tree is `(+ (+ 1 2) 3)`. The two ways to associate natural-number addition give the same numerical answer. The tree comparison therefore tests a property that checking the value alone would miss. The Python explicit corpus evaluates all three. Lean's [`precedence`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03U-a-language-for-pocket-calculators/lean/Calculator.lean#L74), [`parentheses`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03U-a-language-for-pocket-calculators/lean/Calculator.lean#L79) and [`leftAssociation`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03U-a-language-for-pocket-calculators/lean/Calculator.lean#L84) verify the same structures after tokenization.

# Chapter 3 · Evaluate the tree and keep an independent oracle

A literal evaluates to its integer. For a binary node, evaluate each child and apply the node's operator. This is structural recursion because each call handles a proper subtree. The proof equations [`sumValue`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03U-a-language-for-pocket-calculators/lean/Calculator.lean#L66) and [`productValue`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03U-a-language-for-pocket-calculators/lean/Calculator.lean#L69) identify each binary case. For the nested expression `2*(3+4*5)`, start at the innermost multiplication, then add three, then multiply by two. The answer is 46.

The code compares generated trees with Python's own parser only on the common grammar. It walks the resulting Python AST and accepts only integer constants, addition and multiplication. It never runs the input as Python code. Leading zeros are a separate positive fixture for this calculator because Python source does not accept all the same spellings. The independent oracle and the implementation agree on complete trees and integer results for 600 deterministic expressions. This is bounded correspondence evidence. Lean provides executable grammar definitions and theorems for all worked token-level examples. It does not establish a general refinement of the Python implementation.

The lexer scans left to right with bounded token patterns. Under the chosen patterns lexical work is linear in input characters. Parsing consumes each token once and allocates one binary tree node per operator. Tree traversal visits each created node once. Arithmetic and formatting incur extra work because Python integers grow with result size. Auxiliary parsing depth is bounded by parentheses, and recursive evaluation also pays for tree depth in operator chains.

## Lab 3 · Preserve structure in a regression test

Give a test that catches a parser which incorrectly groups addition from the right while still returning six for 1+2+3. Then test an expression where parentheses force a different answer.

Solution. Compare the full displayed tree with `(+ (+ 1 2) 3)`. A right-grouped tree is distinct even though it totals six. Use the paired 14 and 20 examples to catch a change in precedence or grouping. The test suite performs both checks and the generated oracle extends them to mixed nesting. [`groupingExamples`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03U-a-language-for-pocket-calculators/lean/Calculator.lean#L93) also verifies the nested 46 example and multiplication by zero. A useful extension would mutate one grammar rule at a time and count which explicit fixtures expose each mutation.

# Chapter 4 · Reject malformed programs deliberately

A useful error identifies the first boundary the parser cannot cross. At an operator's right side, the factor parser expects an integer or an opening parenthesis. At the end of an unfinished group it expects the closing parenthesis. At the top level, any unexpected remaining token is a trailing token. The expected failure position belongs in the fixture, rather than only asserting a nonzero exit.

Lean uses explicit recursion fuel to make termination apparent to the kernel. A fuel-exhausted result has no tree. The supplied mathematical examples run within the parser's token-derived budget. The Python implementation enforces a separate input bound on tokens and nesting. No theorem here compares the two implementations on all possible texts, so the bounded test coverage and the model theorems are reported separately.

## Lab 4 · Distinguish lexical failure from syntax failure

Predict the error positions for 2%3, `2+*3`, (2+3 and 1+2). Which of these strings tokenize successfully?

Solution. The percent sign is a lexical error at one. The other inputs tokenize. Multiplication where a factor is expected fails at two. The missing close parenthesis is detected at end position four, and the trailing close parenthesis at position three. The JSON corpus checks these observations and the CLI exits with status two for invalid input. Lean's [`rejectIncomplete`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03U-a-language-for-pocket-calculators/lean/Calculator.lean#L88) proves that the token-level model rejects representative invalid forms. That theorem does not specify character offsets.

# Reproduce the project

Build the proof and book projects separately. Run the Python suite before interpreting the examples. A falsifiable research question is whether generated tree comparisons catch more precedence mutations than hand tests alone. Predeclare the mutation set, use identical accepted grammar and count how many variants survive each test family. A defect which changes only association but preserves arithmetic is a useful control. Record the precise expression, produced tree and expected tree for each detected mismatch.

# Primary references

[Python 3.12 regular expressions](https://docs.python.org/3.12/library/re.html#writing-a-tokenizer) documents tokenizing with regular expressions. [Python 3.12 expressions](https://docs.python.org/3.12/reference/expressions.html#operator-precedence) records precedence in the shared subset. [Python 3.12 AST](https://docs.python.org/3.12/library/ast.html) describes the independent oracle interface. [Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents inductive types and recursive definitions.
