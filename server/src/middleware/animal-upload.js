import { randomUUID } from 'node:crypto';
import { mkdirSync } from 'node:fs';
import { open } from 'node:fs/promises';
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

function uploadError(message) {
  const error = new Error(message);
  error.status = 400;
  return error;
}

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
    const extension = path.extname(file.originalname).toLowerCase();
    const expectedExtension = allowedTypes.get(file.mimetype);
    if (!expectedExtension || (extension !== expectedExtension &&
        !(file.fieldname !== 'video' && extension === '.jpeg' &&
          file.mimetype === 'image/jpeg'))) {
      callback(uploadError(file.fieldname === 'video'
        ? 'Unsupported video type. Videos must be MP4, MOV, or WebM.'
        : 'Unsupported image type. Images must be JPEG, PNG, or WebP.'));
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

async function hasValidSignature(file) {
  const handle = await open(file.path, 'r');
  try {
    const buffer = Buffer.alloc(64);
    const { bytesRead } = await handle.read(buffer, 0, buffer.length, 0);
    const header = buffer.subarray(0, bytesRead);

    switch (file.mimetype) {
      case 'image/jpeg':
        return header.length >= 3 &&
          header[0] === 0xff && header[1] === 0xd8 && header[2] === 0xff;
      case 'image/png':
        return header.subarray(0, 8).equals(
          Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
        );
      case 'image/webp':
        return header.length >= 12 &&
          header.toString('ascii', 0, 4) === 'RIFF' &&
          header.toString('ascii', 8, 12) === 'WEBP';
      case 'video/mp4':
      case 'video/quicktime': {
        if (header.length < 16 || header.toString('ascii', 4, 8) !== 'ftyp') {
          return false;
        }
        const boxSize = header.readUInt32BE(0);
        if (boxSize < 16) return false;
        const brandEnd = Math.min(header.length, boxSize);
        const brands = [header.toString('ascii', 8, 12)];
        for (let offset = 16; offset + 4 <= brandEnd; offset += 4) {
          brands.push(header.toString('ascii', offset, offset + 4));
        }
        return file.mimetype === 'video/quicktime'
          ? brands.includes('qt  ')
          : brands.some((brand) => brand !== 'qt  ');
      }
      case 'video/webm':
        return header.length >= 4 &&
          header.subarray(0, 4).equals(Buffer.from([0x1a, 0x45, 0xdf, 0xa3]));
      default:
        return false;
    }
  } finally {
    await handle.close();
  }
}

export async function validateUploadedMedia(files = {}) {
  for (const file of Object.values(files).flat()) {
    if (!await hasValidSignature(file)) {
      throw uploadError(`The contents of ${file.fieldname} do not match its media type.`);
    }
  }
}

export function publicMediaPath(file) {
  return `/uploads/${path.basename(file.filename)}`;
}
