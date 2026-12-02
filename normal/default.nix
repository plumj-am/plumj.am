{
  pkgs,
  lib,
}:
let
  inherit (lib.attrsets)
    attrNames
    attrValues
    unionOfDisjoint
    ;
  inherit (lib.filesystem) readDir;
  inherit (lib.lists)
    drop
    elem
    elemAt
    filter
    foldl'
    head
    length
    sort
    subtractLists
    ;
  inherit (lib.strings)
    concatMapStringsSep
    concatStringsSep
    escapeXML # conveniently works for HTML too
    fileContents
    hasPrefix
    hasSuffix
    match
    readFile
    replaceStrings
    splitString
    trim
    ;
  inherit (lib.trivial)
    max
    throwIf
    throwIfNot
    ;

  root = ./.;

  siteTitle = "plumjam";
  baseUrl = "https://plumj.am";

  readTemplate = path: fileContents (root + "/${path}");

  fill = vars: replaceStrings (map (k: "{{${k}}}") (attrNames vars)) (attrValues vars);

  parseFrontmatter =
    relPath: path:
    let
      # normalise CRLF, and wrap in newlines so the delimiters always match
      raw = "\n" + replaceStrings [ "\r\n" ] [ "\n" ] (readFile path) + "\n";
      parts = splitString "\n+++\n" raw;
    in
    if head parts != "" then
      throw "${relPath}: missing frontmatter"
    else if length parts < 3 then
      throw "${relPath}: unterminated frontmatter"
    else
      {
        path = relPath;
        fields = fromTOML <| elemAt parts 1;
        body = trim (concatStringsSep "\n+++\n" (drop 2 parts));
      };
  validDate = d: match "[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])" d != null;

  parsePost =
    name:
    let
      post = parseFrontmatter "posts/${name}" (root + "/posts/${name}");
      required = [
        "title"
        "date"
        "edited"
        "slug"
        "brief"
      ];
      missing = subtractLists (attrNames post.fields) required;
    in
    throwIf (missing != [ ]) "${post.path}: missing frontmatter key '${head missing}'"
    <| throwIfNot (validDate post.fields.date) "${post.path}: invalid date '${post.fields.date}'"
    <|
      throwIfNot (validDate post.fields.edited)
        "${post.path}: invalid edited date '${post.fields.edited}'"
        post;

  parsePage =
    name:
    let
      page = parseFrontmatter "pages/${name}" (root + "/pages/${name}");
    in
    page
    // {
      inherit name;
      fields = {
        active = "";
      }
      // page.fields;
    };

  pageNames = filter (hasSuffix ".html") <| attrNames <| readDir (root + "/pages");

  postNames =
    filter (n: hasSuffix ".md" n && !(hasPrefix "_" n)) <| attrNames <| readDir (root + "/posts");

  pages = map parsePage pageNames;

  posts =
    let
      parsed = sort (a: b: a.fields.date > b.fields.date) <| map parsePost postNames;
      invalid = filter (p: match "[a-z0-9-]+" p.fields.slug == null) parsed;
    in
    throwIf (parsed == [ ]) "no posts found in ${toString root}/posts"
    <| throwIf (
      invalid != [ ]
    ) "${(head invalid).path}: invalid slug '${(head invalid).fields.slug}'" parsed;

  pageTemplate = readTemplate "templates/page.html";
  postTemplate = readTemplate "templates/post.html";
  blogTemplate = readTemplate "templates/blog.html";
  listTemplate = readTemplate "templates/blog_list.html";

  headPartial = readTemplate "partials/head.html";
  navPartial = readTemplate "partials/nav.html";
  footerPartial = readTemplate "partials/footer.html";

  atomEntryTemplate = readTemplate "templates/atom_entry.xml";
  atomFeedTemplate = readTemplate "templates/atom_feed.xml";

  navKeys = [
    "home"
    "blog"
    "contact"
  ];
  markNav =
    active:
    throwIf (active != "" && !(elem active navKeys)) "unknown nav key '${active}'"
    <| replaceStrings (map (k: ''data-nav="${k}"'') navKeys) (map (
      k: if k == active then ''aria-current="page"'' else ""
    ) navKeys) navPartial;

  renderPage =
    { body, active }:
    fill {
      HEAD = headPartial;
      NAV = markNav active;
      FOOTER = footerPartial;
      BODY = body;
    } pageTemplate;

  renderMarkdown =
    slug: body:
    let
      html = pkgs.runCommandLocal "post-${slug}.html" {
        nativeBuildInputs = [ pkgs.cmark-gfm ];
        passAsFile = [ "body" ];
        inherit body;
      } ''cmark-gfm --unsafe "$bodyPath" > $out'';
    in
    trim <| readFile html;

  renderedPosts = map (
    post:
    let
      inherit (post) fields;

      postBody = fill {
        TITLE = escapeXML fields.title;
        DATE = escapeXML fields.date;
        EDITED = escapeXML fields.edited;
        CONTENT = renderMarkdown fields.slug post.body;
      } postTemplate;
    in
    {
      file = {
        name = "blog/${fields.slug}.html";
        text = renderPage {
          body = postBody;
          active = "blog";
        };
      };
      entry = fill {
        SLUG = escapeXML fields.slug;
        TITLE = escapeXML fields.title;
        DATE = escapeXML fields.date;
        BRIEF = escapeXML fields.brief;
      } listTemplate;
    }
  ) posts;

  blogFile = {
    name = "blog.html";
    text = renderPage {
      body = fill {
        BLOG_LIST = concatMapStringsSep "\n" (r: r.entry) renderedPosts;
      } blogTemplate;
      active = "blog";
    };
  };

  pageFiles = map (p: {
    inherit (p) name;
    text = renderPage {
      inherit (p) body;
      inherit (p.fields) active;
    };
  }) pages;

  atomTimestamp = d: "${d}T00:00:00Z";

  latestEdited = foldl' max "" (map (p: p.fields.edited) posts);

  atomEntry =
    p:
    let
      f = p.fields;
      url = "${baseUrl}/blog/${f.slug}.html";
    in
    fill {
      TITLE = escapeXML f.title;
      URL = url;
      PUBLISHED = atomTimestamp f.date;
      UPDATED = atomTimestamp f.edited;
      BRIEF = escapeXML f.brief;
    } atomEntryTemplate;

  atomFeed =
    pkgs.writeText "atom.xml"
    <| fill {
      TITLE = escapeXML siteTitle;
      BASE_URL = baseUrl;
      UPDATED = atomTimestamp latestEdited;
      POSTS = concatMapStringsSep "\n" atomEntry posts;
    } atomFeedTemplate;

  tailwindCss =
    pkgs.runCommand "tailwind.css"
      {
        nativeBuildInputs = [ pkgs.tailwindcss_4 ];
      }
      ''
        tailwindcss --input "${root}/input.css" --output $out --minify
      '';

  staticEntries = {
    assets = root + "/assets";
    fonts = root + "/fonts";
    "fonts.css" = root + "/fonts.css";
    "tailwind.css" = tailwindCss;
    "atom.xml" = atomFeed;
  };

  # one collision check across everything
  siteEntries =
    foldl' unionOfDisjoint staticEntries
    <| map (f: {
      ${f.name} = pkgs.writeText (baseNameOf f.name) f.text;
    })
    <| pageFiles ++ map (r: r.file) renderedPosts ++ [ blogFile ];

  siteFarm = pkgs.linkFarm "site-src" siteEntries;
in
pkgs.runCommand "site" { } ''
  cp --recursive --dereference --no-preserve=mode ${siteFarm} $out/
  echo "generated ${toString <| length pages} pages and ${toString <| length posts} posts"
''
