#!/usr/bin/env nu

def build [] {
   try {
      nix build .#normal
      print "build succeeded"
   } catch {
      print --stderr "build failed; trying again on next change"
   }
}

def main [] {
   let root = jj workspace root

   build

   job spawn {
      python3 -m http.server 8080 --directory $"($root)/result"
   }

   for _ in (watch . --glob $"($root)/normal/**") {
      build
   }
}
