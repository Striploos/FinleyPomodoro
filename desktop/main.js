const { app, BrowserWindow, ipcMain, Notification, shell, session } = require('electron');
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');

const WWW_DIR = path.resolve(__dirname, 'www');
const DESKTOP_OAUTH_CLIENT_ID = process.env.FP_GOOGLE_CLIENT_ID || '';
const DESKTOP_OAUTH_CLIENT_SECRET = process.env.FP_GOOGLE_CLIENT_SECRET || '';

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.webmanifest': 'application/manifest+json; charset=utf-8',
  '.png': 'image/png',
  '.wav': 'audio/wav',
  '.svg': 'image/svg+xml',
  '.xml': 'application/xml',
  '.txt': 'text/plain'
};

let server;
let mainWindow;
let localPort = 0;
let baseUrl = '';
let pendingOAuth = null;

function startLocalServer() {
  return new Promise((resolve) => {
    server = http.createServer((req, res) => {
      const reqUrl = new URL(req.url || '/', 'http://127.0.0.1');

      // Loopback OAuth2 callback (/oauth/callback)
      if (reqUrl.pathname === '/oauth/callback') {
        const code = reqUrl.searchParams.get('code');
        const state = reqUrl.searchParams.get('state');
        const err = reqUrl.searchParams.get('error');
        res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
        res.end('<!doctype html><html><body style="font-family:system-ui;background:#071928;color:#f8fafc;display:flex;align-items:center;justify-content:center;height:100vh;margin:0"><p>Connexion terminée. Vous pouvez fermer cet onglet et revenir sur FlowPomodoro.</p></body></html>');
        if (pendingOAuth && state === pendingOAuth.state) {
          clearTimeout(pendingOAuth.timer);
          const { resolve: ok, reject: fail } = pendingOAuth;
          pendingOAuth = null;
          if (err || !code) fail(new Error(err || 'Code OAuth2 manquant.'));
          else ok({ code });
        }
        return;
      }

      const reqPath = reqUrl.pathname;
      const rel = reqPath === '/' ? 'index.html' : reqPath.replace(/^\/+/, '');
      const fullPath = path.resolve(WWW_DIR, rel);
      if (fullPath !== WWW_DIR && !fullPath.startsWith(WWW_DIR + path.sep)) {
        res.writeHead(403);
        return res.end('Forbidden');
      }
      fs.readFile(fullPath, (err, data) => {
        if (err) {
          res.writeHead(404);
          return res.end('Not found');
        }
        const ext = path.extname(fullPath).toLowerCase();
        res.writeHead(200, { 'Content-Type': MIME[ext] || 'application/octet-stream' });
        res.end(data);
      });
    });
    server.listen(0, '127.0.0.1', () => {
      localPort = server.address().port;
      resolve(localPort);
    });
  });
}

async function createWindow() {
  const port = await startLocalServer();
  baseUrl = `http://localhost:${port}`;

  mainWindow = new BrowserWindow({
    width: 1180,
    height: 780,
    minWidth: 380,
    minHeight: 560,
    autoHideMenuBar: true,
    backgroundColor: '#071928',
    title: 'FlowPomodoro',
    icon: path.join(__dirname, 'assets', 'icon.png'),
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: true
    }
  });

  mainWindow.webContents.setWindowOpenHandler(({ url }) => {
    if (url.startsWith('https://flowpomodoro-2026.firebaseapp.com') || url.startsWith('https://accounts.google.com')) {
      return {
        action: 'allow',
        overrideBrowserWindowOptions: {
          width: 500,
          height: 680,
          autoHideMenuBar: true,
          webPreferences: {
            contextIsolation: true,
            nodeIntegration: false,
            sandbox: true
          }
        }
      };
    }
    if (url.startsWith('https://calendar.google.com') || url.startsWith('https://github.com/Striploos/FlowPomodoro')) {
      shell.openExternal(url);
    }
    return { action: 'deny' };
  });

  mainWindow.webContents.on('will-navigate', (event, url) => {
    if (!url.startsWith(baseUrl)) {
      event.preventDefault();
    }
  });

  await mainWindow.loadURL(`${baseUrl}/index.html`);
}

ipcMain.handle('fp-google-oauth', async (event) => {
  const senderUrl = event?.senderFrame?.url || '';
  if (!baseUrl || !senderUrl.startsWith(baseUrl)) {
    throw new Error('Origine IPC non autorisée.');
  }
  if (!DESKTOP_OAUTH_CLIENT_ID) {
    return { fallbackPopup: true };
  }

  if (pendingOAuth) {
    clearTimeout(pendingOAuth.timer);
    pendingOAuth.reject(new Error('Nouvelle tentative démarrée.'));
    pendingOAuth = null;
  }

  const codeVerifier = crypto.randomBytes(32).toString('base64url');
  const codeChallenge = crypto.createHash('sha256').update(codeVerifier).digest('base64url');
  const state = crypto.randomBytes(16).toString('hex');
  const redirectUri = `http://127.0.0.1:${localPort}/oauth/callback`;

  const authUrl = new URL('https://accounts.google.com/o/oauth2/v2/auth');
  authUrl.searchParams.set('client_id', DESKTOP_OAUTH_CLIENT_ID);
  authUrl.searchParams.set('redirect_uri', redirectUri);
  authUrl.searchParams.set('response_type', 'code');
  authUrl.searchParams.set('scope', 'openid email profile');
  authUrl.searchParams.set('code_challenge', codeChallenge);
  authUrl.searchParams.set('code_challenge_method', 'S256');
  authUrl.searchParams.set('state', state);
  authUrl.searchParams.set('prompt', 'select_account');

  const codePromise = new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      if (pendingOAuth && pendingOAuth.state === state) {
        pendingOAuth = null;
        reject(new Error('Délai dépassé pour la connexion Google (3 minutes).'));
      }
    }, 180000);
    pendingOAuth = { state, resolve, reject, timer };
  });

  await shell.openExternal(authUrl.toString());
  const { code } = await codePromise;

  const params = new URLSearchParams({
    client_id: DESKTOP_OAUTH_CLIENT_ID,
    code,
    code_verifier: codeVerifier,
    redirect_uri: redirectUri,
    grant_type: 'authorization_code'
  });
  if (DESKTOP_OAUTH_CLIENT_SECRET) params.set('client_secret', DESKTOP_OAUTH_CLIENT_SECRET);

  const tokenResp = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: params.toString()
  });
  const tokenData = await tokenResp.json().catch(() => ({}));
  if (!tokenResp.ok || !tokenData.id_token) {
    throw new Error(tokenData.error_description || tokenData.error || 'Échec échange OAuth2 Google.');
  }
  return { idToken: tokenData.id_token, accessToken: tokenData.access_token || null };
});

ipcMain.on('fp-notify', (_event, { title, body }) => {
  if (Notification.isSupported()) {
    new Notification({ title: title || 'FlowPomodoro', body: body || '' }).show();
  }
});

app.whenReady().then(() => {
  // Retirer le jeton "Electron/x.y.z" du User-Agent pour compatibilité Google OAuth
  const cleanUa = session.defaultSession.getUserAgent().replace(/\s*Electron\/[^\s]+/i, '');
  session.defaultSession.setUserAgent(cleanUa);
  createWindow();
});

app.on('window-all-closed', () => {
  if (server) server.close();
  if (process.platform !== 'darwin') app.quit();
});
