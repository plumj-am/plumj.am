//! Routes and the document layout.

pub mod blog;
pub mod contact;

use std::{
    env,
    path::{
        Path,
        PathBuf,
    },
};

use libs::data::ME;
use topcoat::{
    Result,
    context::Cx,
    cookie::RouterBuilderCookieExt as _,
    dev,
    font::{
        self,
        Font,
        fontsource::fontsource_font,
    },
    icon::icon,
    router::{
        Router,
        RouterBuilderDirectoryExt as _,
        RouterBuilderDiscoverExt as _,
        Slot,
        StatusCode,
        content::Css,
        error::NotFoundError,
        layout,
        module_router,
        not_found,
        page,
        route,
    },
    view::{
        Unescaped,
        View,
        error_boundary,
        view,
    },
};

use crate::{
    behaviour,
    components::{
        footer,
        navbar,
        page_template,
    },
    icons::simple_icons,
    theme,
};

/// The site font.
pub const FONT: Font = fontsource_font!(JETBRAINS_MONO, weight: [400]);

/// `GET /tailwind.css` - the stylesheet rendered by the build script.
#[route(GET "/tailwind.css")]
async fn stylesheet() -> Result<Css<&'static [u8]>> {
    Ok(Css(include_bytes!(concat!(
        env!("OUT_DIR"),
        "/tailwind.css"
    ))))
}

/// Builds the site router.
#[must_use]
pub fn router() -> Router {
    module_router!()
        .discover()
        .cookies()
        .serve_dir("/assets/{*rest}", assets_dir())
        .build()
}

/// The directory holding the static files served below `/assets`.
///
/// A deployment points `PLUMJAM_ASSETS_DIR` at the installed copy; during
/// development the crate's own `assets` directory is used.
fn assets_dir() -> PathBuf {
    env::var_os("PLUMJAM_ASSETS_DIR").map_or_else(
        || Path::new(env!("CARGO_MANIFEST_DIR")).join("assets"),
        PathBuf::from,
    )
}

// Serves every otherwise unmatched URL through the layouts.
not_found!();

/// The document wrapping every page.
#[layout]
async fn shell(cx: &Cx, slot: Slot<'_>) -> Result<impl View> {
    Ok(view! {
        <!DOCTYPE html>
        <html data-theme=(theme::current(cx).as_str())>
            <head>
                <meta charset="utf-8">
                <meta name="viewport" content="width=device-width, initial-scale=1">
                <title>"plumjam"</title>
                dev::script()
                font::link(font: FONT)
                <link rel="icon" href="/assets/favicon.ico">
                <link rel="stylesheet" href="/tailwind.css">
            </head>
            <body class="min-h-screen flex flex-col min-w-full">
                navbar()
                <main class="flex flex-col grow max-w-5xl w-full mx-auto">
                    error_boundary(
                        fallback: |error| {
                            if error.downcast_ref::<NotFoundError>().is_none() {
                                return Err(error);
                            }
                            Ok(view! {
                                (StatusCode::NOT_FOUND)
                                <div class="w-full py-16 px-4 lg:px-0">
                                    <h1 class="text-3xl font-bold mb-3">"Page not found"</h1>
                                    <p class="opacity-70">"404 -- this page does not exist."</p>
                                </div>
                            })
                        },
                        (slot)
                    )
                </main>
                footer()
                <script>(Unescaped::new_unchecked(behaviour::page_behaviour()))</script>
            </body>
        </html>
    })
}

#[page]
pub async fn home() -> Result<impl View> {
    let learning = ME.learning_langs.join(", ");

    let body = view! {
        <div class="text-center">
            <div class="px-2 md:px-0 max-w-prose mx-auto">
                <p class="text-fg">"Self-taught software developer since 2024."</p>
                <p class="text-fg mt-4">"Trying to shift my focus away from the web dev world..."</p>
                <p class="text-fg mt-4">"Currently enjoying and learning: "(learning)"."</p>
                <p class="text-fg mt-4 mb-6">"If you're looking for help with a project or a new teammate, shoot me an email! :]"</p>
            </div>
            <hr class="opacity-10">
        </div>
        <div class="flex flex-wrap gap-8 sm:gap-32 px-2 mx-auto">
            <div>
                <h3 class="font-semibold mb-2 text-fg">"Languages"</h3>
                <ul class="text-sm text-fg opacity-80 space-y-1">
                    for lang in ME.langs {
                        <li>"• "(lang)</li>
                    }
                </ul>
            </div>
            <div>
                <h3 class="font-semibold mb-2 text-fg">"Frameworks"</h3>
                <ul class="text-sm text-fg opacity-80 space-y-1">
                    for framework in ME.frameworks {
                        <li>"• "(framework)</li>
                    }
                </ul>
            </div>
        </div>
        <hr class="opacity-10">
        <div class="flex gap-4 justify-center">
            for social in ME.socials {
                <a class="group flex items-center text-fg hover:text-purple-light transition-all duration-100 overflow-hidden p-1" href=(social.url) target="_blank" rel="noopener noreferrer">
                    match social.name {
                        "GitHub" => icon(data: simple_icons::GITHUB, label: "GitHub"),
                        "Forgejo" => icon(data: simple_icons::FORGEJO, label: "Forgejo"),
                        "Xitter" => icon(data: simple_icons::X, label: "X"),
                        "Matrix" => icon(data: simple_icons::MATRIX, label: "Matrix"),
                        _ => "",
                    }
                    <span class="ml-2 hidden sm:flex transition-all duration-100 whitespace-nowrap">(social.name)</span>
                </a>
            }
        </div>
    };

    Ok(view! {
        page_template(title: ME.name, logo: true, email: true, (body))
    })
}
