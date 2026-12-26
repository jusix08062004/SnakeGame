fn main() {
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() == Ok("windows") {
        let mut res = winresource::WindowsResource::new();
        res.set_icon("resources/snake.ico")
            .set("ProductName", "SnakeGame")
            .set("FileDescription", "SnakeGame - Rust Edition (raylib)")
            .set("CompanyName", "JusiX (@jusix08062004)")
            .set("LegalCopyright", "Copyright (c) 2026 JusiX (@jusix08062004)")
            .set("FileVersion", "1.2.0.0")
            .set("ProductVersion", "1.2.0.0");
        res.compile().expect("Failed to compile Windows resources");
    }
}
