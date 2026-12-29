structure TrieTests =
struct
  fun run () =
    let
      val t0 = MPT.empty ()
    in
      Harness.section "MPT basic operations";

      Harness.checkBool "lookup empty" (false, Option.isSome (MPT.lookup t0 "key"));

      let
        val t1 = MPT.insert t0 "hello" "world"
      in
        Harness.checkString "lookup after insert" ("world", valOf (MPT.lookup t1 "hello"));
        Harness.checkBool "lookup missing" (false, Option.isSome (MPT.lookup t1 "hell"));

        let
          val t2 = MPT.insert t1 "hell" "yes"
        in
          Harness.checkString "lookup prefix key" ("yes", valOf (MPT.lookup t2 "hell"));
          Harness.checkString "lookup original still there" ("world", valOf (MPT.lookup t2 "hello"));

          let
            val t3 = MPT.delete t2 "hell"
          in
            Harness.checkBool "after delete gone" (false, Option.isSome (MPT.lookup t3 "hell"));
            Harness.checkString "original after delete" ("world", valOf (MPT.lookup t3 "hello"))
          end
        end
      end;

      Harness.section "MPT root changes";
      let
        val ta = MPT.insert t0 "a" "1"
        val tb = MPT.insert t0 "b" "1"
      in
        Harness.check "different keys have different roots" (MPT.root ta <> MPT.root tb)
      end;

      Harness.section "MPT toList";
      let
        val t = MPT.insert (MPT.insert (MPT.insert t0 "c" "3") "a" "1") "b" "2"
        val lst = MPT.toList t
      in
        Harness.checkStringList "toList keys in order"
          (["a", "b", "c"], List.map (fn (k, _) => k) lst)
      end;

      Harness.section "MPT size / isEmpty / member / keys / values / fromList";
      let
        val t = MPT.fromList [("car","1"),("cat","2"),("dog","3"),("do","4")]
      in
        Harness.checkBool "empty isEmpty" (true, MPT.isEmpty t0);
        Harness.checkBool "nonempty not isEmpty" (false, MPT.isEmpty t);
        Harness.checkBool "deleted-all isEmpty"
          (true, MPT.isEmpty (MPT.delete (MPT.insert t0 "x" "1") "x"));
        Harness.checkInt "size 4" (4, MPT.size t);
        Harness.checkInt "size empty" (0, MPT.size t0);
        Harness.checkBool "member present" (true, MPT.member t "cat");
        Harness.checkBool "member prefix-only absent" (true, MPT.member t "do");
        Harness.checkBool "member absent" (false, MPT.member t "ca");
        Harness.checkStringList "keys lexicographic"
          (["car","cat","do","dog"], MPT.keys t);
        Harness.checkStringList "values by key"
          (["1","2","4","3"], MPT.values t);
        Harness.checkInt "fromList later wins"
          (1, case MPT.lookup (MPT.fromList [("k","old"),("k","new")]) "k" of
                SOME "new" => 1 | _ => 0)
      end;

      Harness.section "MPT prefix queries";
      let
        val t = MPT.fromList [("car","1"),("cart","2"),("cat","3"),("dog","4"),("do","5")]
      in
        Harness.checkStringList "withPrefix 'ca' keys"
          (["car","cart","cat"], List.map #1 (MPT.withPrefix t "ca"));
        Harness.checkStringList "withPrefix 'car' includes self"
          (["car","cart"], List.map #1 (MPT.withPrefix t "car"));
        Harness.checkStringList "withPrefix empty = all"
          (["car","cart","cat","do","dog"], List.map #1 (MPT.withPrefix t ""));
        Harness.checkStringList "withPrefix absent = []"
          ([], List.map #1 (MPT.withPrefix t "z"));
        Harness.checkBool "hasPrefix present" (true, MPT.hasPrefix t "ca");
        Harness.checkBool "hasPrefix exact key" (true, MPT.hasPrefix t "cat");
        Harness.checkBool "hasPrefix absent" (false, MPT.hasPrefix t "x");
        Harness.checkBool "hasPrefix partial-but-no-key" (true, MPT.hasPrefix t "c");
        Harness.checkString "longestPrefixMatch 'dogs'"
          ("dog", #1 (valOf (MPT.longestPrefixMatch t "dogs")));
        Harness.checkString "longestPrefixMatch 'doge' value"
          ("4", #2 (valOf (MPT.longestPrefixMatch t "doge")));
        Harness.checkString "longestPrefixMatch prefers shorter 'door'"
          ("do", #1 (valOf (MPT.longestPrefixMatch t "door")));
        Harness.checkBool "longestPrefixMatch none" (true, MPT.longestPrefixMatch t "zzz" = NONE)
      end;

      Harness.section "MPT fold / mapValues / filter / union";
      let
        val t = MPT.fromList [("a","1"),("b","2"),("c","3")]
      in
        Harness.checkString "fold concatenates values in key order"
          ("123", MPT.fold (fn (_, v, acc) => acc ^ v) "" t);
        Harness.checkStringList "mapValues doubles"
          (["11","22","33"], MPT.values (MPT.mapValues (fn v => v ^ v) t));
        Harness.checkStringList "mapValues keeps keys"
          (["a","b","c"], MPT.keys (MPT.mapValues (fn v => v ^ v) t));
        Harness.checkStringList "filter keeps b,c"
          (["b","c"], MPT.keys (MPT.filter (fn (k, _) => k <> "a") t));
        let
          val a = MPT.fromList [("x","ax"),("y","ay")]
          val b = MPT.fromList [("y","by"),("z","bz")]
          val u = MPT.union a b
        in
          Harness.checkStringList "union keys" (["x","y","z"], MPT.keys u);
          Harness.checkString "union left-biased on y" ("ay", valOf (MPT.lookup u "y"));
          Harness.checkString "union takes z from b" ("bz", valOf (MPT.lookup u "z"))
        end
      end;

      Harness.section "MPT rootWith / root determinism";
      let
        val t1 = MPT.fromList [("a","1"),("b","2")]
        val t2 = MPT.fromList [("b","2"),("a","1")]
      in
        Harness.checkBool "root insertion-order independent" (true, MPT.root t1 = MPT.root t2);
        Harness.checkBool "rootWith reflects custom hash"
          (true, MPT.rootWith (fn s => Int.toString (String.size s)) t1
                 = MPT.rootWith (fn s => Int.toString (String.size s)) t2);
        Harness.checkBool "rootWith identity differs by content"
          (true, MPT.rootWith (fn s => s) t1
                 <> MPT.rootWith (fn s => s) (MPT.insert t1 "c" "3"))
      end;

      Harness.section "MPT serialized form";
      let
        fun dump kvs = MPT.rootWith (fn s => s) (MPT.fromList kvs)
      in
        Harness.checkString "dump of an empty trie" ("E", dump []);
        Harness.checkString "dump of plain values"
          ("[V:Xa([V:])]", dump [("","X"),("a","")]);
        Harness.checkString "dump carries the length of a value with a bracket"
          ("[Na([V2:x]])b([V1:[])]", dump [("a","x]"),("b","[")]);
        Harness.checkString "parentheses need no length"
          ("[V:f(x)]", dump [("","f(x)")]);
        Harness.checkBool "value that looks like a sibling node"
          (false, dump [("a","1])b([V:2")] = dump [("a","1"),("b","2")]);
        Harness.checkBool "value that closes its parent"
          (false, dump [("a","1"),("b","2])")] = dump [("a","1])"),("ab","2")]);
        Harness.checkBool "value that looks like a child node"
          (false, dump [("","Xa([V:1])")] = dump [("","X"),("a","1")]);
        Harness.checkBool "value that looks like a length-prefixed child node"
          (false, dump [("","Xa([V1:1])")] = dump [("","X"),("a","1")]);
        Harness.checkBool "value that looks like a length"
          (false, dump [("","1:[")] = dump [("","[")])
      end;

      Harness.section "MPT delete back to empty";
      let
        val e = MPT.root t0
        fun insDel k = MPT.root (MPT.delete (MPT.insert t0 k "1") k)
        val ab = MPT.fromList [("a","1"),("abc","2")]
      in
        Harness.checkString "insert then delete \"a\"" (e, insDel "a");
        Harness.checkString "insert then delete \"abc\"" (e, insDel "abc");
        Harness.checkString "insert then delete the empty key" (e, insDel "");
        Harness.checkString "delete from an empty trie" (e, MPT.root (MPT.delete t0 "a"));
        Harness.checkString "delete both keys, short first"
          (e, MPT.root (MPT.delete (MPT.delete ab "a") "abc"));
        Harness.checkString "deleting one key leaves the other's root"
          (MPT.root (MPT.fromList [("a","1")]), MPT.root (MPT.delete ab "abc"));
        Harness.checkString "deleting the empty key keeps the rest"
          (MPT.root ab, MPT.root (MPT.delete (MPT.insert ab "" "v") ""))
      end;

      Harness.section "MPT stored digests stay valid";
      (* 31 * 5381 + ord "E" = 0x28BE0 *)
      Harness.checkString "root of the empty trie" ("28BE0", MPT.root t0);
      (* Computed with the first release. *)
      Harness.checkString "root of plain bindings" ("63B03E10",
        MPT.root (MPT.fromList [("","v"),("a","f(x)"),("abc","2"),("b[","")]));

      Harness.section "properties (sml-check)";
      let
        (* small alphabet + short lengths so keys/prefixes actually overlap,
           keeping test cases small and fast. *)
        val genString = Check.resize 6 (Check.stringOf (Check.charRange (#"a", #"d")))
        val genKV = Check.tuple2 (genString, genString)
        val genList = Check.resize 15 (Check.listOf genKV)

        fun quote s = "\"" ^ s ^ "\""
        fun showPair (k, v) = "(" ^ quote k ^ "," ^ quote v ^ ")"
        fun showPairList xs = "[" ^ String.concatWith "," (List.map showPair xs) ^ "]"
        fun showStrList xs = "[" ^ String.concatWith "," (List.map quote xs) ^ "]"

        fun dedupStr ks =
          List.foldr
            (fn (k, acc) => if List.exists (fn k' => k' = k) acc then acc else k :: acc)
            [] ks

        (* insert-then-lookup round trips. *)
        val () =
          Harness.check "prop: insert-then-lookup returns the inserted value"
            (case Check.quickCheck
                    (Check.forAll
                       (Check.tuple3 (genList, genString, genString))
                       (fn (xs, k, v) => showPairList xs ^ " k=" ^ quote k ^ " v=" ^ quote v)
                       (fn (xs, k, v) =>
                          let val t = MPT.fromList xs
                              val t' = MPT.insert t k v
                          in MPT.lookup t' k = SOME v end)) of
                 Check.Passed _ => true
               | Check.Failed _ => false)

        (* withPrefix agrees with a naive linear scan over the trie's own
           key set using String.isPrefix. *)
        val () =
          Harness.check "prop: withPrefix matches a naive linear-scan reference"
            (case Check.quickCheck
                    (Check.forAll
                       (Check.tuple2 (genList, genString))
                       (fn (xs, p) => showPairList xs ^ " prefix=" ^ quote p)
                       (fn (xs, p) =>
                          let
                            val t = MPT.fromList xs
                            val allKeys = MPT.keys t
                            val naive = List.filter (fn k => String.isPrefix p k) allKeys
                            val actual = List.map #1 (MPT.withPrefix t p)
                          in naive = actual end)) of
                 Check.Passed _ => true
               | Check.Failed _ => false)

        (* deleting an inserted key removes it and only it. *)
        val () =
          Harness.check "prop: delete removes exactly the deleted key"
            (case Check.quickCheck
                    (Check.forAll
                       (Check.tuple3 (genList, genString, genString))
                       (fn (xs, k, v) => showPairList xs ^ " k=" ^ quote k ^ " v=" ^ quote v)
                       (fn (xs, k, v) =>
                          let
                            val t = MPT.fromList xs
                            val t1 = MPT.insert t k v
                            val t2 = MPT.delete t1 k
                            val othersUnchanged =
                              List.all
                                (fn (k2, _) => k2 = k orelse MPT.lookup t2 k2 = MPT.lookup t1 k2)
                                (MPT.toList t1)
                          in MPT.lookup t2 k = NONE andalso othersUnchanged end)) of
                 Check.Passed _ => true
               | Check.Failed _ => false)

        (* inserting a set of distinct keys yields a trie of exactly that
           size. *)
        val () =
          Harness.check "prop: size after inserting N distinct keys = N"
            (case Check.quickCheck
                    (Check.forAll genList showPairList
                       (fn xs =>
                          let val distinct = dedupStr (List.map #1 xs)
                              val t = MPT.fromList (List.map (fn k => (k, k)) distinct)
                          in MPT.size t = List.length distinct end)) of
                 Check.Passed _ => true
               | Check.Failed _ => false)

        (* hasPrefix agrees exactly with "withPrefix is nonempty". *)
        val () =
          Harness.check "prop: hasPrefix agrees with withPrefix nonemptiness"
            (case Check.quickCheck
                    (Check.forAll
                       (Check.tuple2 (genList, genString))
                       (fn (xs, p) => showPairList xs ^ " prefix=" ^ quote p)
                       (fn (xs, p) =>
                          let val t = MPT.fromList xs
                          in MPT.hasPrefix t p = (not (null (MPT.withPrefix t p))) end)) of
                 Check.Passed _ => true
               | Check.Failed _ => false)
      in
        ()
      end
    end
end
