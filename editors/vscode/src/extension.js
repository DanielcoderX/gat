// ============================================================================
// editors/vscode/src/extension.js - VS Code Extension Client for Gat LSP
// ============================================================================

const fs = require('fs');
const path = require('path');
const vscode = require('vscode');
const { LanguageClient } = require('vscode-languageclient/node');

let client;

function findGatBinary(context) {
  const isWin = process.platform === 'win32';
  const binName = isWin ? 'gat.exe' : 'gat';

  const cfg = vscode.workspace.getConfiguration('gat');
  const configured = cfg.get('executablePath');
  if (configured && typeof configured === 'string' && configured.trim().length > 0) {
    return configured.trim();
  }

  const candidates = [];
  if (vscode.workspace.workspaceFolders) {
    for (const folder of vscode.workspace.workspaceFolders) {
      candidates.push(path.join(folder.uri.fsPath, 'bin', binName));
    }
  }
  if (context && context.extensionPath) {
    candidates.push(path.resolve(context.extensionPath, '..', '..', 'bin', binName));
  }

  for (const c of candidates) {
    if (fs.existsSync(c)) {
      return c;
    }
  }
  return binName;
}

function activate(context) {
  const gatBin = findGatBinary(context);

  const serverOptions = {
    run: { command: gatBin, args: ['lsp'] },
    debug: { command: gatBin, args: ['lsp'] }
  };

  const clientOptions = {
    documentSelector: [{ scheme: 'file', language: 'gat' }],
    synchronize: {
      fileEvents: vscode.workspace.createFileSystemWatcher('**/*.gat')
    }
  };

  client = new LanguageClient(
    'gatLanguageServer',
    'Gat Language Server',
    serverOptions,
    clientOptions
  );

  client.start();
}

function deactivate() {
  if (!client) {
    return undefined;
  }
  return client.stop();
}

module.exports = {
  activate,
  deactivate
};
