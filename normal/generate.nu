#!/usr/bin/env nu
# Generate every page of the normal site from `pages/`, `partials/`, and `posts/`.
let root = $env.FILE_PWD | path expand
let posts_dir = $root | path join "posts"
let pages_dir = $root | path join "pages"
let partials_dir = $root | path join "partials"
let templates_dir = $root | path join "templates"
let generated_dir = $root | path join "generated"
let blog_dir = $generated_dir | path join "blog"

def html-escape []: string -> string {
   str replace --all "&" "&amp;"
   | str replace --all "<" "&lt;"
   | str replace --all ">" "&gt;"
}

def parse-frontmatter [path: path] {
   let raw = open --raw $path

   if not ($raw | str starts-with "---\n") {
      error make $"($path): missing frontmatter"
   }

   let after_opening = $raw | str substring 4..

   let closing = $after_opening | str index-of "\n---\n"

   if $closing < 0 {
      error make $"($path): unterminated frontmatter"
   }

   let frontmatter = $after_opening | str substring 0..<$closing

   let body = $after_opening | str substring ($closing + 5).. | str trim

   let fields = $frontmatter
   | lines
   | where $it =~ ":"
   | parse "{key}: {value}"
   | each {
			{
				key: $in.key
				value: ($in.value | str trim | str trim --char '"')
			}
		}
   | reduce --fold {} {|row, acc| $acc | insert $row.key $row.value }

   {path: $path, fields: $fields, body: $body}
}

def parse-post [path: path] {
   let post = parse-frontmatter $path

   for key in ["title" "date" "edited" "slug" "brief"] {
      if not (($post.fields | columns) | any {|name| $name == $key }) {
         error make $"($path): missing frontmatter key '($key)'"
      }
   }

   $post
}

def parse-page [path: path] {
   let page = parse-frontmatter $path

   let fields = if $page.fields has "active" {
      $page.fields
   } else {
      $page.fields | insert active ""
   }

   $page | update fields $fields
}

def render-page [
   template: string
   head: string
   nav: string
   footer: string
   body: string
   active: string
] {
   let active_class = " text-[var(--color-fg)] bg-[var(--color-active)] hover:bg-[var(--color-active)] text-base-light border-fg border-r-1"

   let nav_rendered = $nav
   | str replace --all "{{HOME_ACTIVE}}" (if $active == "home" { $active_class } else { "" })
   | str replace --all "{{BLOG_ACTIVE}}" (if $active == "blog" { $active_class } else { "" })
   | str replace --all "{{CONTACT_ACTIVE}}" (if $active == "contact" { $active_class } else { "" })
   | str replace --all "{{HOME_SCALE}}" (if $active == "home" { "sm:scale-150" } else { "sm:group-hover:scale-150" })
   | str replace --all "{{BLOG_SCALE}}" (if $active == "blog" { "sm:scale-150" } else { "sm:group-hover:scale-150" })
   | str replace --all "{{CONTACT_SCALE}}" (if $active == "contact" { "sm:scale-150" } else { "sm:group-hover:scale-150" })

   $template
   | str replace --all "{{HEAD}}" $head
   | str replace --all "{{NAV}}" $nav_rendered
   | str replace --all "{{FOOTER}}" $footer
   | str replace --all "{{BODY}}" $body
}

def main [] {
   let pages = glob ($pages_dir | path join "*.html")
   | each { parse-page $in }

   let posts = glob ($posts_dir | path join "*.md")
   | where { ($in | path basename) != "template.md" }
   | each { parse-post $in }
   | sort-by { $in.fields.date } --reverse

   if ($posts | is-empty) {
      error make $"no posts found in ($posts_dir)"
   }

   let total = $posts | length

   let page_template = open --raw ($templates_dir | path join "page.html")

   let post_template = open --raw ($templates_dir | path join "post.html")

   let blog_template = open --raw ($templates_dir | path join "blog.html")

   let listing_template = open --raw ($templates_dir | path join "listing.html")

   let head = open --raw ($partials_dir | path join "head.html") | str trim

   let nav = open --raw ($partials_dir | path join "nav.html")

   let footer = open --raw ($partials_dir | path join "footer.html") | str trim

   rm --recursive --force $generated_dir

   mkdir $generated_dir

   cp --recursive ($root | path join "assets") $generated_dir

   cp --recursive ($root | path join "fonts") $generated_dir

   cp ($root | path join "fonts.css") $generated_dir

   for page in $pages {
      let name = $page.path | path basename

      let rendered = render-page $page_template $head $nav $footer $page.body $page.fields.active

      $rendered | save --force ($generated_dir | path join $name)
   }

   mkdir $blog_dir

   let listing_entries = $posts
   | enumerate
   | each {
			let post = $in.item
			let number = $total - $in.index

			let post_body = $post_template
			| str replace --all "{{NUMBER}}" ($number | into string)
			| str replace --all "{{TITLE}}" ($post.fields.title | html-escape)
			| str replace --all "{{DATE}}" ($post.fields.date | html-escape)
			| str replace --all "{{EDITED}}" ($post.fields.edited | html-escape)
			| str replace --all "{{CONTENT}}" ($post.body | cmark-gfm --unsafe | str trim)

			let rendered_post = render-page $page_template $head $nav $footer $post_body "blog"

			let slug = $post.fields.slug
			$rendered_post | save --force ($blog_dir | path join $"($slug).html")

			$listing_template
			| str replace --all "{{SLUG}}" ($slug | html-escape)
			| str replace --all "{{NUMBER}}" ($number | into string)
			| str replace --all "{{TITLE}}" ($post.fields.title | html-escape)
			| str replace --all "{{DATE}}" ($post.fields.date | html-escape)
			| str replace --all "{{BRIEF}}" ($post.fields.brief | html-escape)
		}
   | str join "\n"

   let blog_body = $blog_template | str replace --all "{{LISTING}}" $listing_entries

   let rendered_blog = render-page $page_template $head $nav $footer $blog_body "blog"

   $rendered_blog | save --force ($generated_dir | path join "blog.html")

   print $"generated ($pages | length) pages and ($total) posts"
}
