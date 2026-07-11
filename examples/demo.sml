(* demo.sml - build a Merkle-Patricia Trie from a small key/value set, then
   exercise lookup, prefix queries, traversal, and the persistent update
   operations. Deterministic: identical output on every run and both
   compilers. *)

structure M = MPT

val () = print "=== sml-trie demo ===\n\n"

val t = M.fromList [
  ("apple",  "fruit"),
  ("app",    "shortened"),
  ("apply",  "verb"),
  ("banana", "fruit"),
  ("band",   "music")
]

val () = print ("size            = " ^ Int.toString (M.size t) ^ "\n")
val () = print ("root digest     = " ^ M.root t ^ "\n")

val () = print "\n-- lookup --\n"
val () = List.app
  (fn k => print ("  lookup " ^ k ^ " = "
                  ^ (case M.lookup t k of SOME v => v | NONE => "<absent>") ^ "\n"))
  ["apple", "app", "grape"]

val () = print "\n-- prefix queries --\n"
val () = print ("  hasPrefix \"app\"   = " ^ Bool.toString (M.hasPrefix t "app") ^ "\n")
val () = print ("  withPrefix \"app\"  = ["
                ^ String.concatWith ","
                    (List.map (fn (k, v) => k ^ "=" ^ v) (M.withPrefix t "app"))
                ^ "]\n")
val () = print ("  longestPrefixMatch \"applying\" = "
                ^ (case M.longestPrefixMatch t "applying" of
                       SOME (k, v) => k ^ "=" ^ v
                     | NONE => "<none>")
                ^ "\n")

val () = print "\n-- whole-trie traversal (lexicographic) --\n"
val () = print ("  keys   = [" ^ String.concatWith "," (M.keys t) ^ "]\n")
val () = print ("  values = [" ^ String.concatWith "," (M.values t) ^ "]\n")

val () = print "\n-- persistent update: delete + union --\n"
val t2 = M.delete t "app"
val () = print ("  after delete \"app\": member \"app\" = "
                ^ Bool.toString (M.member t2 "app") ^ ", original still has it = "
                ^ Bool.toString (M.member t "app") ^ "\n")

val other = M.fromList [("apple", "OVERRIDDEN"), ("cherry", "fruit")]
val merged = M.union t other
val () = print ("  union keys = [" ^ String.concatWith "," (M.keys merged) ^ "]\n")
val () = print ("  union \"apple\" (left-biased) = "
                ^ (case M.lookup merged "apple" of SOME v => v | NONE => "<absent>") ^ "\n")
