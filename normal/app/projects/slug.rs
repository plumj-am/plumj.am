//! A single project page.

use libs::data::{
    PROJECTS,
    ProjectInfo,
};
use topcoat::{
    Result,
    context::Cx,
    icon::icon,
    router::{
        StatusCode,
        href,
        module_param,
        page,
        path_param,
    },
    view::{
        View,
        component,
        view,
    },
};

use crate::{
    app::projects,
    icons::{
        lucide,
        simple_icons,
    },
    markdown,
};

module_param!(pub slug);

/// Renders the project identified by the URL slug.
#[page]
pub async fn page(cx: &Cx) -> Result<impl View> {
    let slug: &str = path_param::<Slug>(cx);

    Ok(view! {
        <div class="w-full py-6 flex flex-col gap-6 px-4 lg:px-0">
            match PROJECTS.iter().find(|project| project.clean_name() == slug) {
                Some(project) => project_detail(project: project),
                None => project_missing(slug: slug.to_owned()),
            }
            <a href=(href!(projects::page)) class="group border border-fg p-4 hover:bg-purple-light hover:scale-[1.01] transition-all duration-100 text-fg">
                "← Back to all projects."
            </a>
        </div>
    })
}

/// The details of one project.
#[component]
async fn project_detail(project: &'static ProjectInfo) -> Result<impl View> {
    Ok(view! {
        <header class="border border-fg p-6 flex flex-col gap-4">
            <div class="flex flex-col gap-2">
                <p class="text-xs uppercase tracking-widest opacity-60">(project.project_type.as_str())</p>
                <h1 class="text-3xl sm:text-4xl font-bold text-purple-light">(project.name)</h1>
                <p class="text-lg opacity-80 max-w-prose">(project.short_desc)</p>
            </div>
            <div class="flex flex-wrap gap-2">
                for technology in project.tech_used {
                    <span class="text-xs px-2 py-1 bg-green-light text-fg">(technology)</span>
                }
            </div>
            <div class="flex flex-wrap gap-3">
                if let Some(url) = project.github_url() {
                    <a class="flex items-center gap-2 border border-fg px-3 py-2 text-sm hover:bg-purple-light transition-colors" href=(url) target="_blank" rel="noopener noreferrer">
                        icon(data: simple_icons::GITHUB, label: "GitHub")
                        "GitHub"
                    </a>
                }
                if let Some(url) = project.forgejo_url() {
                    <a class="flex items-center gap-2 border border-fg px-3 py-2 text-sm hover:bg-purple-light transition-colors" href=(url) target="_blank" rel="noopener noreferrer">
                        icon(data: simple_icons::FORGEJO, label: "Forgejo")
                        "Forgejo"
                    </a>
                }
                if let Some(url) = project.npm_url {
                    <a class="flex items-center gap-2 border border-fg px-3 py-2 text-sm hover:bg-purple-light transition-colors" href=(url) target="_blank" rel="noopener noreferrer">
                        icon(data: simple_icons::NPM, label: "npm")
                        "npm"
                    </a>
                }
                if let Some(url) = project.crate_url {
                    <a class="flex items-center gap-2 border border-fg px-3 py-2 text-sm hover:bg-purple-light transition-colors" href=(url) target="_blank" rel="noopener noreferrer">
                        icon(data: simple_icons::RUST, label: "crates.io")
                        "crates.io"
                    </a>
                }
                if let Some(url) = project.site_url {
                    <a class="flex items-center gap-2 border border-fg px-3 py-2 text-sm hover:bg-purple-light transition-colors" href=(url) target="_blank" rel="noopener noreferrer">
                        icon(data: lucide::GLOBE, label: "Website")
                        "Website"
                    </a>
                }
            </div>
        </header>
        <section class="border border-fg p-6">
            <h2 class="text-2xl font-bold mb-4">"About"</h2>
            match project.long_desc {
                Some(description) => {
                    <div class="markdown">(markdown::to_html(description))</div>
                },
                None => {
                    <p class="opacity-60">"Detailed write-up coming soon -- the links above point to the code and releases in the meantime."</p>
                },
            }
        </section>
        if let Some(media) = project.media {
            <section class="border border-fg p-6">
                <h2 class="text-2xl font-bold mb-4">"Media"</h2>
                <div class="grid sm:grid-cols-2 gap-4">
                    for url in media {
                        <img class="w-full border border-fg object-cover" src=(url) alt=(project.name)>
                    }
                </div>
            </section>
        }
    })
}

/// The view shown when no project matches the URL slug.
#[component]
async fn project_missing(slug: String) -> Result<impl View> {
    Ok(view! {
        (StatusCode::NOT_FOUND)
        <section class="border border-fg p-6">
            <p class="text-xs uppercase tracking-widest opacity-60">"404"</p>
            <h1 class="text-3xl font-bold text-fg mb-2">"Project not found"</h1>
            <p class="opacity-70">"No project matches the slug "(slug)"."</p>
        </section>
    })
}
