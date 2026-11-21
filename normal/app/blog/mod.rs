//! The blog index.

pub mod slug;

use topcoat::{
    Result,
    router::{
        href,
        page,
    },
    view::{
        View,
        view,
    },
};

use crate::{
    components::page_template,
    posts,
};

/// Lists every post, newest first.
#[page]
pub async fn page() -> Result<impl View> {
    let body = view! {
        <div class="flex max-w-prose flex-col gap-6 px-2 md:px-0 mx-auto">
            for (index, post) in posts::all().iter().enumerate() {
                let number = posts::all().len() - index;

                <a
                    href=(href!(slug::page, slug::Slug(post.slug.clone())))
                    class="group grid grid-cols-[auto_1fr_auto] items-baseline gap-x-4 gap-y-1 text-fg hover:text-purple-light transition-all duration-100"
                >
                    <span class="opacity-60">(number)": "</span>
                    <span class="min-w-0 font-semibold">(&post.title)</span>
                    <span class="justify-self-end text-sm opacity-60">"["(&post.date)"]"</span>
                    <span class="col-start-2 col-span-2 text-sm opacity-70">(&post.brief)</span>
                </a>
            }
        </div>
    };

    Ok(view! {
        page_template(title: "Blog", logo: false, email: false, (body))
    })
}
