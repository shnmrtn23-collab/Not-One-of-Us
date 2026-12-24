# Phone relay for the web version

The web version of the game runs in a browser, and a browser can't accept
connections from phones. This small relay sits online in between: the game
opens a "room" on it, the phones scan the code on screen and join that room.
It's a Cloudflare Worker, and Cloudflare's free plan covers it.
(The PC, Android TV and Windows versions don't need it: phones connect to them directly.)

## Deploy it (once, about 10 minutes)

1. Make a free Cloudflare account at https://dash.cloudflare.com/sign-up
2. Install Node.js (LTS) from https://nodejs.org
3. In a terminal, in this `relay` folder:

       python build_page.py
       npx wrangler login
       npx wrangler deploy

   `wrangler login` opens a browser to sign in. `deploy` prints the relay's
   address, like `https://not-one-of-us-relay.<you>.workers.dev`.
4. Put that address (without `https://`) in the game: Project Settings >
   add `not_one_of_us/relay_host`, or set `RELAY_URL` in `net/relay_host.gd`.
5. Export the Web build again and upload it.

Run `python build_page.py` and `npx wrangler deploy` again whenever the phone
page (`net/web/controller.html`) changes.

## Try it locally

    npx wrangler dev --port 8787

then run `tests/relay_test.tscn` in Godot.
