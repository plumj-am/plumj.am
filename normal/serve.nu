#!/usr/bin/env nu
def main [] {
   let cwd = $env.FILE_PWD | path expand

   nu ($cwd | path join "generate.nu")

   tailwindcss --input $"($cwd)/input.css" --output $"($cwd)/generated/tailwind.css" --minify

   try {
      python3 -m http.server 8080 --directory $"($cwd)/generated"
   } catch {|e|
      error make $"Failed to start the server: ($e)"
   }
}
