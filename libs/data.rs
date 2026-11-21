pub struct SocialLink {
    pub name: &'static str,
    pub url:  &'static str,
    pub icon: &'static str,
}

pub struct Me {
    pub name:              &'static str,
    pub image_url:         &'static str,
    pub email:             &'static str,
    pub location:          &'static str,
    pub langs:             &'static [&'static str],
    pub learning_langs:    &'static [&'static str],
    pub scripting:         &'static [&'static str],
    pub operating_systems: &'static [&'static str],
    pub frameworks:        &'static [&'static str],
    pub tools:             &'static [&'static str],
    pub socials:           &'static [SocialLink],
}

pub static ME: Me = Me {
    name:              "plumjam",
    image_url:         "https://github.com/plumj-am.png",
    email:             "contact@plumj.am",
    location:          "Poland",
    langs:             &["Rust", "Nix", "TypeScript", "Svelte", "Go"],
    learning_langs:    &["Haskell", "fasm"],
    scripting:         &["Nushell", "Bash", "Python"],
    operating_systems: &["NixOS", "Debian", "Windows >7", "MacOS >14"],
    frameworks:        &[
        "Rust: Topcoat, Dioxus, Axum, Poem",
        "Nix: Dendritic, flake-parts",
        "Go: Chi",
        "TypeScript: Astro, Next.js",
        "Svelte: SvelteKit",
    ],
    tools:             &["Docker", "GitHub Actions", "K3s"],
    socials:           &[
        SocialLink {
            name: "GitHub",
            url:  "https://github.com/plumj-am",
            icon: "fa-brands fa-github",
        },
        SocialLink {
            name: "Forgejo",
            url:  "https://git.plumj.am/plumjam",
            icon: "fa-brands fa-git-alt",
        },
        SocialLink {
            name: "Xitter",
            url:  "https://x.com/plumj_am",
            icon: "fa-brands fa-twitter",
        },
        SocialLink {
            name: "Matrix",
            url:  "https://matrix.to/#/@plumjam:plumj.am",
            icon: "fa fa-comment",
        },
    ],
};
