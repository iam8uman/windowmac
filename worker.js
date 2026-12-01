// Redirect the bare domain to the canonical www host; everything else is static assets.
export default {
  fetch(request, env) {
    const url = new URL(request.url);
    if (url.hostname === "windowmac.app") {
      url.hostname = "www.windowmac.app";
      return Response.redirect(url.toString(), 301);
    }
    return env.ASSETS.fetch(request);
  },
};
