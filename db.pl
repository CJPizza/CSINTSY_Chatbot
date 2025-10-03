% --- dynamic facts that we can add/remove later ---
:- dynamic woman/1.         % girls
:- dynamic man/1.           % boys
:- dynamic parent_of/2.     % someone is the parent of someone
:- dynamic sibling_of/2.    % siblings (brothers or sisters)
:- dynamic name/1.          % store names we’ve seen

% --- printed messages (just for output) ---
print_impossible :- write("<?>\tI—I can''t parse that. Not in this language... not in this logic.").
print_learned :- write("<?>\tWell, well... the family web grows thicker.").

% --- print stuff in a list (like names) ---
print_list([]).
print_list([H]) :- format('~w~n', H).  % if only 1 thing, just print it
print_list([H|T]) :- format('~w, ', [H]), print_list(T).  % print with commas

% --- make sure the name is stored ---
assert_name(Name) :- (name(Name) -> true; assertz(name(Name))).

% --- format list of names into a string ---
format_name_list([], "No one... the bloodline ends here.").  % empty? no one
format_name_list([Single], FormattedName) :- 
    capitalize_name(Single, CapitalizedAtom),
    atom_string(CapitalizedAtom, FormattedName).
format_name_list([H|T], Result) :-
    length([H|T], Len),
    Len > 1,
    maplist(capitalize_name, [H|T], CapitalizedList),
    maplist(atom_string, CapitalizedList, StrList),
    atomic_list_concat(StrList, ', ', Result).

% --- first letter uppercase, rest lowercase ---
capitalize_name(LowerAtom, CapitalizedAtom) :-
    atom_chars(LowerAtom, [FirstChar|RestChars]),
    upcase_atom(FirstChar, UpperFirstChar),
    atom_chars(CapitalizedAtom, [UpperFirstChar|RestChars]).

% --- check if 2 people are somehow related (siblings, parent, etc.) ---
are_relatives(X, Y) :-
    X \= Y,
    (sibling_of(X, Y) ; 
     parent_of(X, Y) ; parent_of(Y, X) ;
     ancestor_of(X, Y) ; ancestor_of(Y, X) ;
     (parent_of(P, X), parent_of(P, Y), X \= Y) ;  % same parent
     (grandparent_of(G, X), grandparent_of(G, Y), X \= Y) ;  % same grandparent
     aunt_of(X, Y) ; aunt_of(Y, X) ;
     uncle_of(X, Y) ; uncle_of(Y, X)).

% --- is X an ancestor of Y? (parent, grandparent, etc.) ---
ancestor_of(X,Y) :- parent_of(X,Y).
ancestor_of(X,Y) :- parent_of(X,Z), ancestor_of(Z,Y).

% --- is X a descendant of Y? (child, grandchild, etc.) ---
desc_of(X,Y) :- ancestor_of(Y,X).

% --- check if making Parent -> Child creates a loop (like child becomes their own parent) ---
would_create_cycle(Parent, Child) :-
    Parent = Child.
would_create_cycle(Parent, Child) :-
    ancestor_of(Child, Parent).

% --- check if someone already has 2 parents ---
has_two_parents(Child) :-
    findall(P, parent_of(P, Child), Parents),
    length(Parents, Count),
    Count >= 2.

% --- check if two people are from the same gen (siblings or cousins) ---
same_generation(X, Y) :-
    sibling_of(X, Y).
same_generation(X, Y) :-
    parent_of(P1, X), parent_of(P2, Y),
    sibling_of(P1, P2).

wrong_generation(Parent, Child) :-
    same_generation(Parent, Child).

% --- adding facts: parent/child/siblings ---
assert_father(Father, Child) :-
    Father \= Child,
    assert_name(Father),
    assert_name(Child),
    (would_create_cycle(Father, Child) -> fail; true),
    (woman(Father) -> fail; true),  % can't be a woman if he’s the dad
    (man(Father) -> true; assertz(man(Father))),
    (parent_of(Father, Child) -> true; assertz(parent_of(Father, Child))).

assert_mother(Mother, Child) :-
    Mother \= Child,
    assert_name(Mother),
    assert_name(Child),
    (would_create_cycle(Mother, Child) -> fail; true),
    (man(Mother) -> fail; true),  % can’t be a man if she’s the mom
    (woman(Mother) -> true; assertz(woman(Mother))),
    (parent_of(Mother, Child) -> true; assertz(parent_of(Mother, Child))).

assert_sibling(Sib1, Sib2) :-
    Sib1 \= Sib2,
    assert_name(Sib1),
    assert_name(Sib2),
    \+ ancestor_of(Sib1, Sib2),  % make sure they’re not parent/child
    \+ ancestor_of(Sib2, Sib1),
    (sibling_of(Sib1, Sib2) -> true ; 
     (assertz(sibling_of(Sib1, Sib2)), assertz(sibling_of(Sib2, Sib1)))).

assert_brother(Sib1, Sib2) :-
    assert_sibling(Sib1, Sib2),
    (woman(Sib1) -> fail; true),
    (man(Sib1) -> true; assertz(man(Sib1))).

assert_daughter(Child, Parent) :-
    Child \= Parent,
    assert_name(Child),
    assert_name(Parent),
    (man(Child) -> fail; true),
    (woman(Child) -> true; assertz(woman(Child))),
    (would_create_cycle(Parent, Child) -> fail; true),
    (parent_of(Parent, Child) -> true; assertz(parent_of(Parent, Child))).

assert_son(Child, Parent) :-
    Child \= Parent,
    assert_name(Child),
    assert_name(Parent),
    (woman(Child) -> fail; true),
    (man(Child) -> true; assertz(man(Child))),
    (would_create_cycle(Parent, Child) -> fail; true),
    (parent_of(Parent, Child) -> true; assertz(parent_of(Parent, Child))).

assert_sister(Sib1, Sib2) :-
    assert_sibling(Sib1, Sib2),
    (man(Sib1) -> fail; true),
    (woman(Sib1) -> true; assertz(woman(Sib1))).

% --- add lots of kids to one parent + link them all as siblings ---
assert_all_children([], _).
assert_all_children([Child], Parent) :-
    assert_child_of_parent(Child, Parent).
assert_all_children([Child|Rest], Parent) :-
    assert_child_of_parent(Child, Parent),
    assert_siblings_with_rest(Child, Rest),
    assert_all_children(Rest, Parent).

% --- add child to a parent, safely ---
assert_child_of_parent(Child, Parent) :-
    Child \= Parent,
    assert_name(Child),
    assert_name(Parent),
    (would_create_cycle(Parent, Child) -> fail; true),
    (parent_of(Parent, Child) -> true; assertz(parent_of(Parent, Child))).

% --- link one child to the others as siblings ---
assert_siblings_with_rest(_, []).
assert_siblings_with_rest(Child, [Sibling|Rest]) :-
    assert_sibling(Child, Sibling),
    assert_siblings_with_rest(Child, Rest).

% --- logic rules to check relationships ---
sister_of(X,Y) :- woman(X), sibling_of(X,Y), X \= Y.
brother_of(X,Y) :- man(X), sibling_of(X,Y), X \= Y.

mother_of(X,Y) :- woman(X), parent_of(X,Y), X \= Y.
father_of(X,Y) :- man(X), parent_of(X,Y), X \= Y.
child_of(X,Y) :- parent_of(Y,X), X \= Y.

% --- smarter checks for gendered children ---
daughter_of(X,Y) :- woman(X), child_of(X,Y).
daughter_of(X,Y) :- child_of(X,Y), infer_female_enhanced(X).
son_of(X,Y) :- man(X), child_of(X,Y).
son_of(X,Y) :- child_of(X,Y), infer_male_enhanced(X).

% --- grandparent logic ---
grandparent_of(X,Y) :- parent_of(X,Z), parent_of(Z,Y), X \= Y.
grandfather_of(X,Y) :- man(X), grandparent_of(X,Y).
grandmother_of(X,Y) :- woman(X), grandparent_of(X,Y).

% --- aunt/uncle logic ---
aunt_of(X,Y) :- woman(X), parent_of(Z,Y), sibling_of(X,Z), X \= Y.
uncle_of(X,Y) :- man(X), parent_of(Z,Y), sibling_of(X,Z), X \= Y.

% --- both parents of the same child ---
parents_of(X,Y,Z) :-
    ((father_of(X,Z), mother_of(Y,Z)); (father_of(Y,Z), mother_of(X,Z))),
    X \= Y, X \= Z, Y \= Z.

% --- guess if someone’s a girl by name (ends in a, e, i) ---
infer_female(Name) :-
    \+ man(Name),
    atom_chars(Name, Chars),
    last_char_female(Chars).

infer_male(Name) :-
    \+ woman(Name),
    \+ infer_female(Name).

last_char_female(Chars) :-
    last(Chars, LastChar),
    member(LastChar, [a, e, i]).

last([X], X) :- !.
last([_|T], X) :- last(T, X).

% --- guess gender using relationship facts if available ---
infer_male_from_facts(Person) :-
    son_of(Person, _).
infer_male_from_facts(Person) :-
    father_of(Person, _).
infer_male_from_facts(Person) :-
    brother_of(Person, _).

infer_female_from_facts(Person) :-
    daughter_of(Person, _).
infer_female_from_facts(Person) :-
    mother_of(Person, _).
infer_female_from_facts(Person) :-
    sister_of(Person, _).

% --- better version of gender guessing: use facts first, then fallback to name ---
infer_female_enhanced(Name) :-
    (infer_female_from_facts(Name) -> true ; 
     (\+ man(Name), \+ infer_male_from_facts(Name), infer_female(Name))).

infer_male_enhanced(Name) :-
    (infer_male_from_facts(Name) -> true ; 
     (\+ woman(Name), \+ infer_female_from_facts(Name), infer_male(Name))).

% --- handle queries and statements ---
query(Q, Res) :- 
    (eval_assertion(Q, AssertRes) -> Res = AssertRes ;  % try assertions first
     eval_query(Q, ResAtom), atom_string(ResAtom, Res)).  % if not, maybe it's a question

% --- try to parse and apply an assertion like “A is the father of B” ---
eval_assertion(In, Res) :-
    tokenize_input(In, Tokens),
    phrase(assertion_transformation(ParsedAssertion), Tokens),
    eval_parsed_assertion(ParsedAssertion, Res).

% --- same, but for questions like “who are the siblings of Angela?” ---
eval_query(In, Res) :-
    tokenize_input(In, Tokens),
    phrase(query_transformation(ParsedQuery), Tokens),
    eval_parsed_query(ParsedQuery, Res).

% --- split input into tokens we can use ---
tokenize_input(Input, Tokens) :-
    (atom(Input) -> atom_string(Input, InputStr) ; InputStr = Input),
    split_string(InputStr, ",", "", Parts1),
    atomics_to_string(Parts1, " , ", WithCommaSpaces),
    split_string(WithCommaSpaces, "?", "", Parts2),
    atomics_to_string(Parts2, " ? ", WithAllSpaces),
    split_string(WithAllSpaces, " \t\n", " \t\n", StrTokens),
    exclude(=(""), StrTokens, NonEmptyStrTokens),
    maplist(string_to_atom, NonEmptyStrTokens, Tokens).

% --- turn string into atom (needed for parsing) ---
string_to_atom(String, Atom) :- atom_string(Atom, String).

% --- questions with only 1 subject: e.g. “who are the children of X?” ---
eval_parsed_query(single_subj(Subject, Rels), Res) :- 
    findall(X, call(Rels, X, Subject), RawList),
    sort(RawList, List),  % remove duplicates
    format_name_list(List, Res).

% --- questions like “is A the mother of B?” ---
eval_parsed_query(two_sub(Subject1, Rel, Subject2), Res) :-
    (call(Rel, Subject1, Subject2) -> 
        Res = "Yes... yes, that checks out. The data aligns. The pattern is real";
        Res = "No. No... that would break the whole pattern.").

% --- check if multiple people all match a relationship (e.g. all children of X) ---
eval_parsed_query(multiple_sub(Subjects, Rel, Target), Res) :-
    eval_multiple_query(Subjects, Rel, Target, Res).

% --- question: are A and B relatives? ---
eval_parsed_query(relatives_query(Subject1, Subject2), Res) :-
    (are_relatives(Subject1, Subject2) ->
        Res = "Yes... the bloodlines connect. They share the same family tree.";
        Res = "No. No... distant strangers in the genealogical void.").

% --- run the actual assertion and return response ---
eval_parsed_assertion(father_assertion(Father, Child), Res) :-
    (assert_father(Father, Child) -> 
        Res = "Well, well... the family web grows thicker." ; 
        Res = "I—I can''t parse that. Not in this language... not in this logic.").

eval_parsed_assertion(mother_assertion(Mother, Child), Res) :-
    (assert_mother(Mother, Child) -> 
        Res = "Well, well... the family web grows thicker." ; 
        Res = "I—I can''t parse that. Not in this language... not in this logic.").

eval_parsed_assertion(daughter_assertion(Child, Parent), Res) :-
    (assert_daughter(Child, Parent) -> 
        Res = "Well, well... the family web grows thicker." ; 
        Res = "I—I can''t parse that. Not in this language... not in this logic.").

eval_parsed_assertion(son_assertion(Child, Parent), Res) :-
    (assert_son(Child, Parent) -> 
        Res = "Well, well... the family web grows thicker." ; 
        Res = "I—I can''t parse that. Not in this language... not in this logic.").

eval_parsed_assertion(brother_assertion(Sib1, Sib2), Res) :-
    (assert_brother(Sib1, Sib2) -> 
        Res = "Well, well... the family web grows thicker." ; 
        Res = "I—I can''t parse that. Not in this language... not in this logic.").

eval_parsed_assertion(sister_assertion(Sib1, Sib2), Res) :-
    (assert_sister(Sib1, Sib2) -> 
        Res = "Well, well... the family web grows thicker." ; 
        Res = "I—I can''t parse that. Not in this language... not in this logic.").

eval_parsed_assertion(sibling_assertion(Sib1, Sib2), Res) :-
    (assert_sibling(Sib1, Sib2) -> 
        Res = "Well, well... the family web grows thicker." ; 
        Res = "I—I can''t parse that. Not in this language... not in this logic.").

eval_parsed_assertion(children_assertion(Children, Parent), Res) :-
    (assert_all_children(Children, Parent) -> 
        Res = "Well, well... the family web grows thicker." ; 
        Res = "I—I can''t parse that. Not in this language... not in this logic.").

% --- helper to check all must match (like AND) ---
eval_multiple_query([], _, _, yes).
eval_multiple_query([Subject | Rest], Rel, Target, Res) :-
    (call(Rel, Subject, Target) ->
        eval_multiple_query(Rest, Rel, Target, Res);
        Res = "No. No... that would break the whole pattern.").

% -----------------------
% --- GRAMMAR RULES ---
% -----------------------

% --- parsing questions like “is X the father of Y?” or “who are the siblings of Y?” ---
query_transformation(two_sub(Sub1, Rel, Sub2)) -->
    [are], name(Sub1), [and], name(Sub2), rel(Rel), qmark_optional.
query_transformation(multiple_sub(Subjects, Rel, Target)) -->
    [are], names(Subjects), det, rels(Rel), [of], name(Target), qmark_optional.
query_transformation(two_sub(Sub1, Rel, Sub2)) -->
    [is], name(Sub1), det, rel(Rel), [of], name(Sub2), qmark_optional.
query_transformation(single_subj(Subject, Rels)) -->
    [who], link, det, rels(Rels), [of], name(Subject), qmark_optional.
query_transformation(single_subj(Subject, Rels)) -->
    [who], [is], det, rel_singular(Rels), [of], name(Subject), qmark_optional.
query_transformation(relatives_query(Sub1, Sub2)) -->
    [are], name(Sub1), [and], name(Sub2), [relatives], qmark_optional.

% --- parsing statements like “X is the mother of Y.” ---
assertion_transformation(father_assertion(Father, Child)) -->
    name(Father), [is], [the], [father], [of], name(Child), period_optional.
assertion_transformation(mother_assertion(Mother, Child)) -->
    name(Mother), [is], [the], [mother], [of], name(Child), period_optional.
assertion_transformation(daughter_assertion(Child, Parent)) -->
    name(Child), [is], [a], [daughter], [of], name(Parent), period_optional.
assertion_transformation(son_assertion(Child, Parent)) -->
    name(Child), [is], [a], [son], [of], name(Parent), period_optional.
assertion_transformation(brother_assertion(Sib1, Sib2)) -->
    name(Sib1), [is], [a], [brother], [of], name(Sib2), period_optional.
assertion_transformation(sister_assertion(Sib1, Sib2)) -->
    name(Sib1), [is], [a], [sister], [of], name(Sib2), period_optional.
assertion_transformation(sibling_assertion(Sib1, Sib2)) -->
    name(Sib1), [and], name(Sib2), [are], [siblings], period_optional.
assertion_transformation(children_assertion(Children, Parent)) -->
    names(Children), [are], [children], [of], name(Parent), period_optional.
assertion_transformation(children_assertion(Children, Parent)) -->
    names(Children), [are], [the], [children], [of], name(Parent), period_optional.

% --- misc grammar helpers ---
det --> [the]; [a]; [an]; [].
link --> [are]; [is].

% --- relations (used in query matching) ---
rel_singular(mother_of) --> [mother].
rel_singular(father_of) --> [father].
rel_singular(grandfather_of) --> [grandfather].
rel_singular(grandmother_of) --> [grandmother].
rel_singular(uncle_of) --> [uncle].
rel_singular(aunt_of) --> [aunt].
rel_singular(brother_of) --> [brother].
rel_singular(sister_of) --> [sister].
rel_singular(son_of) --> [son].
rel_singular(daughter_of) --> [daughter].
rel_singular(child_of) --> [child].
rel_singular(parent_of) --> [parent].

rel(grandfather_of) --> [grandfather].
rel(father_of) --> [father].
rel(uncle_of) --> [uncle].
rel(brother_of) --> [brother].
rel(son_of) --> [son].
rel(child_of) --> [child].
rel(grandmother_of) --> [grandmother].
rel(mother_of) --> [mother].
rel(aunt_of) --> [aunt].
rel(sister_of) --> [sister].
rel(daughter_of) --> [daughter].
rel(sibling_of) --> [sibling]; [siblings].
rel(parent_of) --> [parent]; [parents].

rels(sibling_of) --> [siblings].
rels(sister_of) --> [sisters].
rels(brother_of) --> [brothers].
rels(parent_of) --> [parents].
rels(child_of) --> [children].
rels(daughter_of) --> [daughters].
rels(son_of) --> [sons].

% --- match 1 or more names in input ---
names([Name]) --> name(Name).
names([Name1, Name2]) --> name(Name1), [and], name(Name2).
names([Name|Rest]) --> name(Name), [','], !, names(Rest).

% --- store name from token ---
name(Name) -->
    [Atom],
    {
        atom(Atom),
        downcase_atom(Atom, Name),
        (name(Name) -> true ; assertz(name(Name)))
    }.


qmark_optional --> [].
qmark_optional --> [?].
period_optional --> [].
period_optional --> ['.'].