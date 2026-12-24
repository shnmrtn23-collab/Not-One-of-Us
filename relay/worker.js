// Not One of Us - phone relay for the web version of the game.
//
// A browser game can't run a server, so phones can't connect to it directly.
// This tiny Cloudflare Worker (free plan) passes messages between the game and
// the phones in a "room":
//   wss://<relay>/<ROOM>/host   the game (one per room)
//   wss://<relay>/<ROOM>/ws     each phone
//   https://<relay>/<ROOM>      the phone controller page (what the QR code opens)
// Messages are the game's own binary packets. Phone -> game gets one byte in
// front: the phone's number in the room. Game -> phone carries the same byte,
// which the relay strips. An empty message after that byte means "gone".
import PAGE from "./page.js";

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    const parts = url.pathname.split("/").filter(Boolean);
    const room = (parts[0] || "").toUpperCase();
    if (!/^[A-Z]{4}$/.test(room)) {
      return new Response("Not One of Us phone relay. Scan the code on the TV to join.", { headers: { "content-type": "text/plain" } });
    }
    if (parts.length === 1) {
      return new Response(PAGE, { headers: { "content-type": "text/html; charset=utf-8", "cache-control": "no-store" } });
    }
    const id = env.ROOMS.idFromName(room);
    return env.ROOMS.get(id).fetch(req);
  },
};

// Binary messages can arrive as an ArrayBuffer or a Blob depending on the runtime.
async function bytes(data) {
  if (typeof data === "string") return new TextEncoder().encode(data);
  if (data && typeof data.arrayBuffer === "function") return new Uint8Array(await data.arrayBuffer());
  if (ArrayBuffer.isView(data)) return new Uint8Array(data.buffer, data.byteOffset, data.byteLength);
  return new Uint8Array(data);
}

export class Room {
  constructor(state) {
    this.state = state;
    this.host = null;
    this.phones = new Map(); // number -> socket
    this.next = 1;
  }

  async fetch(req) {
    if (req.headers.get("Upgrade") !== "websocket") return new Response("expected a WebSocket", { status: 426 });
    const role = new URL(req.url).pathname.split("/").filter(Boolean)[1];
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    server.accept();
    if (role === "host") this.addHost(server);
    else if (role === "ws") this.addPhone(server);
    else { server.close(1008, "unknown role"); }
    return new Response(null, { status: 101, webSocket: client });
  }

  addHost(ws) {
    if (this.host) { try { this.host.close(1000, "replaced"); } catch (e) {} }
    this.host = ws;
    ws.addEventListener("message", async (e) => {
      const b = await bytes(e.data);
      if (b.length < 1) return;
      const phone = this.phones.get(b[0]);
      if (phone) { try { phone.send(b.slice(1)); } catch (err) {} }
    });
    const gone = () => {
      if (this.host !== ws) return;
      this.host = null;
      for (const p of this.phones.values()) { try { p.close(1001, "game closed"); } catch (e) {} }
      this.phones.clear();
    };
    ws.addEventListener("close", gone);
    ws.addEventListener("error", gone);
  }

  addPhone(ws) {
    if (!this.host || this.phones.size >= 8) { ws.close(1013, "no game in this room"); return; }
    const n = this.next;
    this.next = this.next % 250 + 1;
    this.phones.set(n, ws);
    ws.addEventListener("message", async (e) => {
      if (!this.host) return;
      const b = await bytes(e.data);
      const out = new Uint8Array(b.length + 1);
      out[0] = n; out.set(b, 1);
      try { this.host.send(out); } catch (err) {}
    });
    const gone = () => {
      if (this.phones.get(n) !== ws) return;
      this.phones.delete(n);
      if (this.host) { try { this.host.send(new Uint8Array([n])); } catch (e) {} }
    };
    ws.addEventListener("close", gone);
    ws.addEventListener("error", gone);
  }
}
