# Regenerate tw.css

The pages load `tw.css` instead of the Tailwind Play CDN. When you add a Tailwind class that no page used before, regenerate it:

1. Put `<script src="https://cdn.tailwindcss.com"></script>` and the `tailwind.config` block (font `sans`: ui-rounded, "SF Pro Rounded", Nunito, system-ui, sans-serif) back in a scratch copy of `index.html`.
2. Serve the folder (`python3 -m http.server 8766`), open the copy in a browser.
3. In the console: collect every token of every `.html` file and `i18n.js` (regex `[A-Za-z0-9!\-:/\[\]\.#%_(),]+`), put them as `class` on hidden elements, wait 2 s, then copy the text of the `<style>` elements that contain `--tw-`.
4. Save it as `tw.css` (keep the first comment line).
