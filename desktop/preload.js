const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('FlowPomodoroDesktop', {
  isDesktop: true,
  platform: process.platform,
  notify: (payload) => ipcRenderer.send('fp-notify', payload || {})
});
