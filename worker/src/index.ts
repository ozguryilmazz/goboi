/**
 * Goboi bildirim postacısı (Cloudflare Worker).
 *
 * Firebase Spark planında sunucu olmadığı için bir telefondan diğerine
 * bildirim bu Worker üzerinden gider:
 *
 *   POST /notify   Authorization: Bearer <Firebase ID token>
 *   { "familyId": "...", "to": ["admin","viewer"], "title": "...", "body": "...", "data": { ... } }
 *
 * Worker çağıranın kimliğini doğrular, o ailenin üyesi olduğunu kontrol eder,
 * hedef rollerin cihaz anahtarlarını (fcmTokens) Firestore'dan okur ve FCM ile
 * gönderir. Gizli servis hesabı anahtarı yalnızca Worker'da durur.
 */

export interface Env {
  FIREBASE_PROJECT_ID: string;
  /** Servis hesabı JSON'u (wrangler secret put SERVICE_ACCOUNT_JSON). */
  SERVICE_ACCOUNT_JSON: string;
}

type Role = 'admin' | 'viewer' | 'child';

interface NotifyRequest {
  familyId: string;
  to: Role[];
  title: string;
  body: string;
  data?: Record<string, string>;
}

export default {
  async fetch(req: Request, env: Env): Promise<Response> {
    const url = new URL(req.url);
    if (req.method !== 'POST' || url.pathname !== '/notify') {
      return json({ error: 'not_found' }, 404);
    }

    const idToken = req.headers.get('authorization')?.replace(/^Bearer\s+/i, '');
    if (!idToken) return json({ error: 'unauthenticated' }, 401);

    let uid: string;
    try {
      uid = await verifyFirebaseIdToken(idToken, env.FIREBASE_PROJECT_ID);
    } catch {
      return json({ error: 'unauthenticated' }, 401);
    }

    let body: NotifyRequest;
    try {
      body = (await req.json()) as NotifyRequest;
    } catch {
      return json({ error: 'bad_request' }, 400);
    }
    if (!body.familyId || !Array.isArray(body.to) || !body.title || !body.body) {
      return json({ error: 'bad_request' }, 400);
    }

    const accessToken = await googleAccessToken(env);
    const members = await listMembers(env.FIREBASE_PROJECT_ID, body.familyId, accessToken);
    const caller = members.find((m) => m.uid === uid);
    if (!caller) return json({ error: 'forbidden' }, 403);

    const tokens = members
      .filter((m) => body.to.includes(m.role) && m.uid !== uid)
      .flatMap((m) => m.fcmTokens);

    const results = await Promise.all(
      tokens.map((token) => sendFcm(env.FIREBASE_PROJECT_ID, accessToken, token, body)),
    );
    return json({ sent: results.filter(Boolean).length, total: tokens.length });
  },
};

// ---------------------------------------------------------------- Firestore

interface Member {
  uid: string;
  role: Role;
  fcmTokens: string[];
}

async function listMembers(projectId: string, familyId: string, accessToken: string): Promise<Member[]> {
  const res = await fetch(
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/families/${encodeURIComponent(familyId)}/members?pageSize=50`,
    { headers: { authorization: `Bearer ${accessToken}` } },
  );
  if (!res.ok) throw new Error(`firestore ${res.status}`);
  const data = (await res.json()) as { documents?: FirestoreDoc[] };
  return (data.documents ?? []).map((d) => ({
    uid: d.name.split('/').pop()!,
    role: d.fields.role?.stringValue as Role,
    fcmTokens: (d.fields.fcmTokens?.arrayValue?.values ?? []).map((v) => v.stringValue!).filter(Boolean),
  }));
}

interface FirestoreDoc {
  name: string;
  fields: {
    role?: { stringValue?: string };
    fcmTokens?: { arrayValue?: { values?: { stringValue?: string }[] } };
  };
}

// ---------------------------------------------------------------------- FCM

async function sendFcm(projectId: string, accessToken: string, token: string, msg: NotifyRequest): Promise<boolean> {
  const res = await fetch(`https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`, {
    method: 'POST',
    headers: { authorization: `Bearer ${accessToken}`, 'content-type': 'application/json' },
    body: JSON.stringify({
      message: {
        token,
        notification: { title: msg.title, body: msg.body },
        data: msg.data ?? {},
        android: { priority: 'high' },
      },
    }),
  });
  return res.ok;
}

// ------------------------------------------------------ Google erişim anahtarı

let cachedToken: { value: string; expires: number } | undefined;

async function googleAccessToken(env: Env): Promise<string> {
  if (cachedToken && cachedToken.expires > Date.now() + 60_000) return cachedToken.value;

  const sa = JSON.parse(env.SERVICE_ACCOUNT_JSON) as { client_email: string; private_key: string };
  const now = Math.floor(Date.now() / 1000);
  const assertion = await signJwt(
    {
      iss: sa.client_email,
      scope: 'https://www.googleapis.com/auth/firebase.messaging https://www.googleapis.com/auth/datastore',
      aud: 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    },
    sa.private_key,
  );
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion }),
  });
  if (!res.ok) throw new Error(`oauth ${res.status}`);
  const data = (await res.json()) as { access_token: string; expires_in: number };
  cachedToken = { value: data.access_token, expires: Date.now() + data.expires_in * 1000 };
  return data.access_token;
}

async function signJwt(payload: object, pem: string): Promise<string> {
  const der = base64ToBytes(pem.replace(/-----[^-]+-----/g, '').replace(/\s+/g, ''));
  const key = await crypto.subtle.importKey(
    'pkcs8',
    der,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const unsigned = `${b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }))}.${b64url(JSON.stringify(payload))}`;
  const sig = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, new TextEncoder().encode(unsigned));
  return `${unsigned}.${b64url(new Uint8Array(sig))}`;
}

// ------------------------------------------------ Firebase ID token doğrulama

const JWKS_URL = 'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com';

async function verifyFirebaseIdToken(token: string, projectId: string): Promise<string> {
  const [h, p, s] = token.split('.');
  if (!h || !p || !s) throw new Error('malformed');
  const header = JSON.parse(new TextDecoder().decode(b64urlToBytes(h))) as { kid: string; alg: string };
  const claims = JSON.parse(new TextDecoder().decode(b64urlToBytes(p))) as {
    aud: string; iss: string; sub: string; exp: number; iat: number;
  };
  if (header.alg !== 'RS256') throw new Error('alg');

  const now = Math.floor(Date.now() / 1000);
  if (claims.aud !== projectId) throw new Error('aud');
  if (claims.iss !== `https://securetoken.google.com/${projectId}`) throw new Error('iss');
  if (!claims.sub || claims.exp <= now || claims.iat > now + 300) throw new Error('time');

  const jwks = (await (await fetch(JWKS_URL, { cf: { cacheTtl: 3600 } } as RequestInit)).json()) as {
    keys: (JsonWebKey & { kid: string })[];
  };
  const jwk = jwks.keys.find((k) => k.kid === header.kid);
  if (!jwk) throw new Error('kid');
  const key = await crypto.subtle.importKey('jwk', jwk, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify']);
  const ok = await crypto.subtle.verify(
    'RSASSA-PKCS1-v1_5',
    key,
    b64urlToBytes(s),
    new TextEncoder().encode(`${h}.${p}`),
  );
  if (!ok) throw new Error('signature');
  return claims.sub;
}

// ----------------------------------------------------------------- yardımcılar

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), { status, headers: { 'content-type': 'application/json' } });
}

function b64url(input: string | Uint8Array): string {
  const bytes = typeof input === 'string' ? new TextEncoder().encode(input) : input;
  let bin = '';
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function b64urlToBytes(s: string): Uint8Array {
  return base64ToBytes(s.replace(/-/g, '+').replace(/_/g, '/'));
}

function base64ToBytes(s: string): Uint8Array {
  const bin = atob(s + '='.repeat((4 - (s.length % 4)) % 4));
  return Uint8Array.from(bin, (c) => c.charCodeAt(0));
}
