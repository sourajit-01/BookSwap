'use strict';

const { readFileSync } = require('node:fs');
const { join } = require('node:path');

const catalogPath = join(__dirname, '..', 'assets', 'starter', 'catalog.json');

function readCatalog() {
  const catalog = JSON.parse(readFileSync(catalogPath, 'utf8'));
  if (!Array.isArray(catalog) || catalog.length !== 6) {
    throw new Error('Expected the six reference books.');
  }
  const ids = new Set();
  const slots = new Set();
  for (const row of catalog) {
    const { id, title, coverAsset, starterOrder, type, price, originalPrice } = row;
    if (!/^_starter_[a-z_]+$/.test(id) || ids.has(id)
        || typeof title !== 'string' || !title.trim()
        || !Number.isInteger(starterOrder) || slots.has(starterOrder)
        || !/^assets\/starter\/[a-z_]+\.png$/.test(coverAsset)
        || readFileSync(join(__dirname, '..', coverAsset)).length < 1
        || (type && !['Sell', 'Exchange', 'Donate'].includes(type))
        || (type === 'Sell' && (!Number.isFinite(price) || price <= 0))
        || (originalPrice != null && (!Number.isFinite(originalPrice) || originalPrice <= 0))) {
      throw new Error(`Invalid or duplicate starter metadata: ${id || '(missing ID)'}`);
    }
    ids.add(id);
    slots.add(starterOrder);
  }
  return catalog;
}

async function run(args) {
  const projectIndex = args.indexOf('--project');
  const projectId = projectIndex >= 0 ? args[projectIndex + 1] : null;
  const isApply = args.includes('--apply');
  const books = readCatalog();
  if (!isApply) {
    process.stdout.write(`DRY RUN: would populate starter_books with ${books.length} reference titles:\n`);
    for (const row of books) process.stdout.write(`- ${row.id}: ${row.title}\n`);
    process.stdout.write('No Firebase connection made. Apply requires --apply and an explicit --project ID.\n');
    return;
  }
  if (!projectId || !/^[a-z][a-z0-9-]{4,62}$/.test(projectId)) {
    throw new Error('Pass the exact Firebase project ID using --project <project-id>.');
  }
  const { initializeApp, applicationDefault } = require('firebase-admin/app');
  const { getFirestore, FieldValue } = require('firebase-admin/firestore');
  const opts = { projectId };
  if (!process.env.FIRESTORE_EMULATOR_HOST) opts.credential = applicationDefault();
  const db = getFirestore(initializeApp(opts));
  let added = 0;
  let alreadyPresent = 0;
  for (const entry of books) {
    const { id, coverLines, coverColor, coverInk, ...doc } = entry;
    try {
      // create() is atomic and only succeeds when the stable ID is absent.
      // Re-running cannot replace an operator-edited catalog entry.
      await db.collection('starter_books').doc(id).create({
        ...doc,
        createdAt: FieldValue.serverTimestamp(),
      });
      added++;
    } catch (error) {
      if (![6, '6', 'already-exists', 'ALREADY_EXISTS'].includes(error.code)) throw error;
      alreadyPresent++;
    }
  }
  process.stdout.write(`Starter catalog (${projectId}): added ${added}; kept ${alreadyPresent} existing.\n`);
}

if (require.main === module) {
  run(process.argv.slice(2)).catch((error) => {
    process.stderr.write(`${error.message}\n`);
    process.exitCode = 1;
  });
}
module.exports = { readCatalog, run };
