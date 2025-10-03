# import prolog interface
from pyswip import Prolog

# start prolog engine and load your database
prolog = Prolog()
prolog.consult("db.pl")

# greet the user and explain how things work
print("<?>\tYou made it... you're curious, aren't you?\n")
print('Important: if it\'s a statement, end with "." — if it\'s a question, end with "?"')
print('To quit, just type "exit" or "bye"\n')

# clean up name formatting (remove punctuation + make lowercase)
def format_name(name):
    return name.strip(".,").lower()

# helper to send assertion to prolog and check if it works
def execute_assertion(query_str):
    try:
        result = list(prolog.query(query_str))
        return bool(result)
    except Exception as e:
        error_str = str(e).lower()
        if "fail" in error_str or "impossible" in error_str:
            return False
        else:
            return False

# main loop for user input
while True:
    user = input(">\t").strip()

    # exit program
    if user.lower() in ["exit", "bye"]:
        print("<?>\tDisconnecting… hehe. See you again!")
        print("<?>")
        break

    # hidden debug mode (disabled unless uncommented)
    elif user.lower() == "debug":
        # debug_facts()
        continue

    # if it's a question
    elif user.endswith("?"):
        query_in = user.lower().replace('"', '\\"')  # escape quotes
        try:
            result = list(prolog.query(f'query("{query_in}", Res)'))
            if result:
                res = result[0]['Res']
                if isinstance(res, bytes):
                    res = res.decode("utf-8")
                print(f"<?>\t{res}")
            else:
                print("<?> I—I can't parse that. Not in this language... not in this logic.")
        except Exception as e:
            print(f"<?>\tError: {e}")
            print("<?>\tLet me check the current state...")
            # debug_facts()

    # if it's a statement
    elif user.endswith("."):
        words = user.strip('.').split(' ')

        try:
            # handle sibling assertion
            if 'are siblings' in user:
                a, b = format_name(words[0]), format_name(words[2])
                if not execute_assertion(f"assert_sibling({a},{b})"):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue

            # handle sister
            elif 'is a sister of' in user:
                a, b = format_name(words[0]), format_name(words[5])
                if not execute_assertion(f"assert_sister({a},{b})"):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue

            # handle mother
            elif 'is the mother of' in user:
                a, b = format_name(words[0]), format_name(words[5])
                if not execute_assertion(f"assert_mother({a},{b})"):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue

            # handle father
            elif 'is the father of' in user:
                a, b = format_name(words[0]), format_name(words[5])
                if not execute_assertion(f"assert_father({a},{b})"):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue

            # handle brother
            elif 'is a brother of' in user:
                a, b = format_name(words[0]), format_name(words[5])
                if not execute_assertion(f"assert_brother({a},{b})"):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue

            # handle two parents
            elif 'are the parents of' in user:
                a, b, c = format_name(words[0]), format_name(words[2]), format_name(words[7])
                if not execute_assertion(f"assert_father({a},{c})"):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue
                if not execute_assertion(f"assert_mother({b},{c})"):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue

            # handle daughter (extra check: can't be male)
            elif 'is a daughter of' in user or 'is the daughter of' in user:
                a, b = format_name(words[0]), format_name(words[5])
                try:
                    is_male = list(prolog.query(f"man({a})"))
                    if is_male:
                        print("<?>\tNo. No... that would break the whole pattern.")
                        continue
                except:
                    pass
                if not execute_assertion(f"assert_daughter({a},{b})"):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue

            # handle son
            elif 'is a son of' in user or 'is the son of' in user:
                a, b = format_name(words[0]), format_name(words[5])
                if not execute_assertion(f"assert_son({a},{b})"):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue

            # handle generic child
            elif 'is a child of' in user:
                a, b = format_name(words[0]), format_name(words[5])
                if not execute_assertion(f"assert_mother({b},{a})"):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue

            # grandparent logic not directly asserted
            elif 'is a grandmother of' in user or 'is a grandfather of' in user:
                print("<?>\tGrandparent relations will be inferred from parents.")

            # handle aunt
            elif 'is an aunt of' in user:
                a, b = format_name(words[0]), format_name(words[5])
                if not execute_assertion(f"assert_sister({a},X), parent_of(X,{b})"):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue

            # handle uncle
            elif 'is an uncle of' in user:
                a, b = format_name(words[0]), format_name(words[5])
                if not execute_assertion(f"assert_brother({a},X), parent_of(X,{b})"):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue

            # handle children list
            elif 'are children of' in user or 'are the children of' in user:
                words_clean = [w.strip('.,') for w in words]
                children_idx = next(i for i, w in enumerate(words_clean) if 'children' in w.lower())
                are_idx = next(i for i, w in enumerate(words_clean) if w.lower() == 'are')
                children_part = words_clean[:are_idx]
                parent = format_name(words_clean[-1])

                children_names = []
                for word in children_part:
                    if word.lower() not in ['and', ',', '']:
                        children_names.append(format_name(word))

                children_list_str = '[' + ','.join(children_names) + ']'
                query_str = f"assert_all_children({children_list_str}, {parent})"

                if not execute_assertion(query_str):
                    print("<?>\tNo. No... that would break the whole pattern.")
                    continue

            # success message if no errors
            print("<?>\tWell, well... the family web grows thicker.")

        except Exception as e:
            print(f"<?>\tSomething went wrong: {e}")
            import traceback
            traceback.print_exc()

    # if input is not valid (no . or ?)
    else:
        print("<?>\tI—I can't parse that. Not in this language... not in this logic.\n")
        print('Remember to end the sentence with "." if it is a statement, and end the sentence with "?" if it is a question.\n')