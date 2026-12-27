/* What people say about Windowmac.
 *
 * Add only real quotes, copied word for word, each with a public link to where it was said
 * (a Reddit comment, an X post, a GitHub issue, or an email the person agreed to share).
 * A quote without a url is skipped. With no quotes the section stays hidden.
 *
 * {
 *   quote:  "Exactly what they wrote.",
 *   name:   "Their name or username",
 *   detail: "u/username · r/macapps",     // optional: handle, role or community
 *   source: "Reddit",                      // Reddit | X | GitHub | Email | Product Hunt
 *   url:    "https://www.reddit.com/r/macapps/comments/…",
 *   date:   "Dec 2026"                     // optional
 * }
 */
window.TESTIMONIALS = [
];

(function () {
  var box = document.getElementById("quotes");
  if (!box) return;
  var list = (window.TESTIMONIALS || []).filter(function (t) {
    return t && t.quote && t.name && /^https:\/\//.test(t.url || "");
  }).slice(0, 5);
  if (!list.length) return;

  function el(tag, cls, text) {
    var n = document.createElement(tag);
    if (cls) n.className = cls;
    if (text) n.textContent = text;
    return n;
  }
  var grid = box.querySelector(".quote-grid");
  list.forEach(function (t) {
    var card = el("figure", "quote");
    var q = el("blockquote", "quote-text", t.quote);
    var cap = el("figcaption", "quote-by");
    var who = el("span", "quote-who");
    who.appendChild(el("b", "", t.name));
    if (t.detail) who.appendChild(el("span", "", t.detail));
    var link = el("a", "quote-src", (t.source || "Source") + (t.date ? " · " + t.date : "") + " ↗");
    link.href = t.url; link.target = "_blank"; link.rel = "noopener noreferrer nofollow";
    cap.appendChild(who); cap.appendChild(link);
    card.appendChild(q); card.appendChild(cap);
    grid.appendChild(card);
  });
  box.hidden = false;
  box.closest(".pricing").classList.add("has-quotes");
})();
