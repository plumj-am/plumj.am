//! Contact details.

use libs::data::ME;
use topcoat::{
    Result,
    icon::icon,
    router::page,
    view::{
        View,
        attributes,
        view,
    },
};

use crate::{
    components::page_template,
    icons::{
        lucide,
        simple_icons,
    },
};

// Tailwind's preflight sets `svg { display: block }`; these icons sit inline
// with their text, so they are marked `inline-block`.
const ICON: &str = "w-4 mr-2 inline-block";

/// A contact link: the icon followed by the visible handle.
const LINK_ROW: &str =
    "group inline-flex items-center text-fg hover:text-purple-light transition-all duration-100";

/// Lists the ways to get in touch.
#[page]
pub async fn page() -> Result<impl View> {
    let mailto = format!("mailto:{}", ME.email);

    let body = view! {
        <div class="text-center">
            <div class="px-2 md:px-0 max-w-prose mx-auto">
                <p class="text-fg">"Feel free to reach out via Matrix, Email, or Xitter!"</p>
                <p class="text-fg mt-4 mb-6">"Happy to discuss projects, work, and anything else. My CV is available upon request."</p>
            </div>
            <hr class="opacity-10">
        </div>
        <div class="flex flex-wrap gap-8 sm:gap-32 px-2 mx-auto">
            <div>
                <h3 class="font-semibold mb-2 text-fg">"Talk"</h3>
                <ul class="text-sm text-fg opacity-80 space-y-1">
                    <li>
                        <a class=(LINK_ROW) href=(mailto)>
                            icon(data: lucide::MAIL, label: "Email", attrs: attributes! { class=(ICON) })
                            (ME.email)
                        </a>
                    </li>
                    <li>
                        <a class=(LINK_ROW) href="https://matrix.to/#/@plumjam:plumj.am" target="_blank" rel="noopener noreferrer">
                            icon(data: simple_icons::MATRIX, label: "Matrix", attrs: attributes! { class=(ICON) })
                            "@plumjam:plumj.am"
                        </a>
                    </li>
                    <li>
                        <a class=(LINK_ROW) href="https://x.com/plumj_am" target="_blank" rel="noopener noreferrer">
                            icon(data: simple_icons::X, label: "Xitter", attrs: attributes! { class=(ICON) })
                            "@plumj_am"
                        </a>
                    </li>
                </ul>
            </div>
            <div>
                <h3 class="font-semibold mb-2 text-fg">"Other links"</h3>
                <ul class="text-sm text-fg opacity-80 space-y-1">
                    <li>
                        <a class=(LINK_ROW) href="https://github.com/plumj-am" target="_blank" rel="noopener noreferrer">
                            icon(data: simple_icons::GITHUB, label: "GitHub", attrs: attributes! { class=(ICON) })
                            "GitHub"
                        </a>
                    </li>
                    <li>
                        <a class=(LINK_ROW) href="https://git.plumj.am/plumjam" target="_blank" rel="noopener noreferrer">
                            icon(data: simple_icons::FORGEJO, label: "Forgejo", attrs: attributes! { class=(ICON) })
                            "Forgejo"
                        </a>
                    </li>
                    <li>
                        <a class=(LINK_ROW) href="https://www.npmjs.com/~jamesukiyo" target="_blank" rel="noopener noreferrer">
                            icon(data: simple_icons::NPM, label: "NPM", attrs: attributes! { class=(ICON) })
                            "NPM"
                        </a>
                    </li>
                    <li>
                        <a class=(LINK_ROW) href="https://crates.io/users/plumj-am" target="_blank" rel="noopener noreferrer">
                            icon(data: simple_icons::RUST, label: "Crates.io", attrs: attributes! { class=(ICON) })
                            "Crates"
                        </a>
                    </li>
                </ul>
            </div>
        </div>
    };

    Ok(view! {
        page_template(title: "Contact", logo: false, email: false, (body))
    })
}
