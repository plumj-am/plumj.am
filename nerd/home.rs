//! The home "file".

use libs::data::ME;
use topcoat::{
    Result,
    view::{
        View,
        component,
        view,
    },
};

use crate::{
    components::copy_email_button,
    lines::{
        LineType,
        hi_cursor,
        hi_line,
        line,
        line_numbers,
    },
};

/// The home page.
#[component]
pub async fn home_page() -> Result<impl View> {
    Ok(view! {
        <div class="flex w-full">
            hi_line()
            line_numbers(max_lines: 70)
            <div class="flex flex-col lg:flex-row justify-between w-full">
                profile()
            </div>
        </div>
    })
}

/// The left column: the profile block.
#[component]
pub async fn profile() -> Result<impl View> {
    Ok(view! {
        <div class="flex flex-col">
            hi_cursor()
            line(type_of: LineType::H1, text: "Profile".to_owned(), classes: "w-fit relative")
            line()
            <div class="flex flex-col items-start">
                <img class="w-36 h-36 object-fit rounded-sm" src=(ME.image_url) alt=(ME.name)>
            </div>
            line()
            <div class="line-content">
                // `\u{00A0}` is non-breaking space character for alignment
                <p>"Email: \u{00A0}\u{00A0} "(ME.email)</p>
                copy_email_button()
            </div>
            line(type_of: LineType::P, text: format!("Location: {}", ME.location), classes: "")
            line()
            <div class="grid grid-cols-2 gap-x-8">
                <div class="flex flex-col">
                    line(type_of: LineType::H2, text: "Languages:".to_owned(), classes: "mb-[-1px]")
                    for lang in ME.langs {
                        line(type_of: LineType::P, text: format!("- {lang}"), classes: "")
                    }
                </div>
                <div class="flex flex-col">
                    line(type_of: LineType::H2, text: "Scripting:".to_owned(), classes: "")
                    for script in ME.scripting {
                        line(type_of: LineType::P, text: format!("- {script}"), classes: "")
                    }
                </div>
            </div>
            line()
            <div class="grid grid-cols-2 gap-x-8">
                <div class="flex flex-col">
                    line(type_of: LineType::H2, text: "Frameworks:".to_owned(), classes: "mb-[-1px]")
                    for framework in ME.frameworks {
                        line(type_of: LineType::P, text: format!("- {framework}"), classes: "")
                    }
                </div>
                <div class="flex flex-col">
                    line(type_of: LineType::H2, text: "Tools:".to_owned(), classes: "mb-[-1px]")
                    for tool in ME.tools {
                        line(type_of: LineType::P, text: format!("- {tool}"), classes: "")
                    }
                </div>
            </div>
            line()
            <div class="flex flex-col">
                <img class="max-w-md" src="https://ghchart.rshah.org/592D59/plumj-am" alt="GitHub Contribution Chart">
            </div>
            line()
            <div class="line-content flex flex-row gap-x-6 mt-1">
                for social in ME.socials {
                    <a class="flex items-center text-white hover:text-[#A66AA2] hover:scale-110" href=(social.url) target="_blank" rel="noopener noreferrer">
                        <i class=(format!("{} text-lg h-fit w-fit", social.icon))></i>
                        <p class="ml-2">(social.name)</p>
                    </a>
                }
            </div>
            line()
        </div>
    })
}
