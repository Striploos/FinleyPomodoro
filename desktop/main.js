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

// Keep the data folder of earlier versions, whatever name the installer gives the app.
app.setPath('userData', path.join(app.getPath('appData'), 'FlowPomodoro'));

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
        const idToken = reqUrl.searchParams.get('id_token') || '';
        const accessToken = reqUrl.searchParams.get('access_token') || '';
        const state = reqUrl.searchParams.get('state');
        const err = reqUrl.searchParams.get('error');
        res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
        res.end('<!doctype html><html><body style="font-family:system-ui;background:#071928;color:#f8fafc;display:flex;align-items:center;justify-content:center;height:100vh;margin:0"><p>Connexion terminée. Vous pouvez fermer cet onglet et revenir sur Finley Pomodoro.</p></body></html>');
        if (pendingOAuth && state === pendingOAuth.state) {
          clearTimeout(pendingOAuth.timer);
          const { resolve: ok, reject: fail } = pendingOAuth;
          pendingOAuth = null;
          if (err || (!idToken && !accessToken)) fail(new Error(err || 'Jeton Google manquant.'));
          else ok({ idToken: idToken || null, accessToken: accessToken || null });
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
    // A fixed port keeps the same origin, so localStorage survives restarts; any free port if it is taken.
    server.once('error', () => server.listen(0, '127.0.0.1'));
    server.once('listening', () => {
      localPort = server.address().port;
      resolve(localPort);
    });
    server.listen(47615, '127.0.0.1');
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
    title: 'Finley Pomodoro',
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
    if (url.startsWith('https://calendar.google.com') || url.startsWith('https://github.com/Striploos/FinleyPomodoro')) {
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

ipcMain.handle('fp-google-oauth', async (event, opts) => {
  const senderUrl = event?.senderFrame?.url || '';
  if (!baseUrl || !senderUrl.startsWith(baseUrl)) {
    throw new Error('Origine IPC non autorisée.');
  }

  if (pendingOAuth) {
    clearTimeout(pendingOAuth.timer);
    pendingOAuth.reject(new Error('Nouvelle tentative démarrée.'));
    pendingOAuth = null;
  }

  const state = crypto.randomBytes(16).toString('hex');
  const authUrl = new URL('https://striploos.github.io/FinleyPomodoro/');
  authUrl.searchParams.set('desktopAuthPort', String(localPort));
  authUrl.searchParams.set('desktopAuthState', state);
  if (opts?.calendar) authUrl.searchParams.set('desktopAuthScope', 'calendar');

  const tokenPromise = new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      if (pendingOAuth && pendingOAuth.state === state) {
        pendingOAuth = null;
        reject(new Error('Délai dépassé pour la connexion Google (3 minutes).'));
      }
    }, 180000);
    pendingOAuth = { state, resolve, reject, timer };
  });

  await shell.openExternal(authUrl.toString());
  return await tokenPromise;
});

ipcMain.on('fp-notify', (_event, { title, body }) => {
  if (Notification.isSupported()) {
    new Notification({ title: title || 'Finley Pomodoro', body: body || '' }).show();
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
