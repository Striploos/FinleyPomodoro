const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('FlowPomodoroDesktop', {
  isDesktop: true,
  platform: process.platform,
  googleSignIn: (opts) => ipcRenderer.invoke('fp-google-oauth', { calendar: !!opts?.calendar }),
  notify: (payload) => ipcRenderer.send('fp-notify', payload || {})
});
