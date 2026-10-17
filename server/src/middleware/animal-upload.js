import { randomUUID } from 'node:crypto';
import { mkdirSync } from 'node:fs';
import path from 'node:path';
import multer from 'multer';
import { config } from '../config.js';

mkdirSync(config.uploadDirectory, { recursive: true });

const imageTypes = new Map([
  ['image/jpeg', '.jpg'],
  ['image/png', '.png'],
  ['image/webp', '.webp'],
]);
const videoTypes = new Map([
  ['video/mp4', '.mp4'],
  ['video/quicktime', '.mov'],
  ['video/webm', '.webm'],
]);

const storage = multer.diskStorage({
  destination: config.uploadDirectory,
  filename: (_request, file, callback) => {
    const extensions = file.fieldname === 'video' ? videoTypes : imageTypes;
    callback(null, `${randomUUID()}${extensions.get(file.mimetype)}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 50 * 1024 * 1024, files: 6 },
  fileFilter: (_request, file, callback) => {
    const allowedTypes = file.fieldname === 'video' ? videoTypes : imageTypes;
    if (!allowedTypes.has(file.mimetype)) {
      const error = new Error(`Unsupported media type for ${file.fieldname}.`);
      error.status = 400;
      callback(error);
      return;
    }
    callback(null, true);
  },
});

export const animalUpload = upload.fields([
  { name: 'mainImage', maxCount: 1 },
  { name: 'extraImages', maxCount: 4 },
  { name: 'video', maxCount: 1 },
]);

export function uploadedMediaPaths(files = {}) {
  return Object.values(files).flat().map((file) => file.path);
}

export function publicMediaPath(file) {
  return `/uploads/${path.basename(file.filename)}`;
}
