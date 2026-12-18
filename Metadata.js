// WidgetButton and its tooltip can auto-detect rich text.
function clean(value) {
    return typeof value === "string"
        ? value.slice(0, 256).replace(/[<>\u0000-\u001f\u007f\u202a-\u202e\u2066-\u2069]/g, " ").trim()
        : "";
}
