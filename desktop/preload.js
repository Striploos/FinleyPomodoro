const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('FlowPomodoroDesktop', {
  isDesktop: true,
  platform: process.platform,
  googleSignIn: () => ipcRenderer.invoke('fp-google-oauth'),
  notify: (payload) => ipcRenderer.send('fp-notify', payload || {})
});
