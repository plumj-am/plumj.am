//! The full project list.

pub mod slug;

use libs::data::PROJECTS;
use topcoat::{
    Result,
    router::page,
    view::{
        View,
        view,
    },
};

use crate::components::project_card;

/// Lists every project.
#[page]
pub async fn page() -> Result<impl View> {
    Ok(view! {
        <div class="w-full py-6 px-4 lg:px-0">
            <div class="flex items-end justify-between mb-6">
                <div>
                    <p class="text-xs uppercase tracking-widest opacity-60">"Portfolio"</p>
                    <h1 class="text-3xl sm:text-4xl font-bold text-purple-light">"Projects"</h1>
                </div>
                <p class="text-sm opacity-60">(PROJECTS.len())" total"</p>
            </div>
            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                for project in PROJECTS {
                    project_card(project: project)
                }
            </div>
        </div>
    })
}
