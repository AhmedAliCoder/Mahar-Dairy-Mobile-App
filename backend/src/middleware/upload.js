const multer = require('multer');
const path = require('path');
const crypto = require('crypto');
const fs = require('fs');
const { UPLOAD_DIR } = require('../utils/helpers');

fs.mkdirSync(UPLOAD_DIR, { recursive: true });

const IMAGE_EXT = new Set(['.jpg', '.jpeg', '.png', '.webp', '.gif', '.heic']);
const VIDEO_EXT = new Set(['.mp4', '.mov', '.mkv', '.webm', '.3gp', '.avi']);

const storage = multer.diskStorage({
  destination: UPLOAD_DIR,
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    cb(null, `${Date.now()}-${crypto.randomBytes(8).toString('hex')}${ext}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 100 * 1024 * 1024, files: 6 },
  fileFilter: (_req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    // Flutter's MultipartFile.fromPath may send application/octet-stream, so check extension too
    const okMime = file.mimetype === 'application/octet-stream';
    const ok =
      file.fieldname === 'video'
        ? VIDEO_EXT.has(ext) && (file.mimetype.startsWith('video/') || okMime)
        : IMAGE_EXT.has(ext) && (file.mimetype.startsWith('image/') || okMime);
    if (!ok) {
      const err = new Error(`Invalid file type for "${file.fieldname}"`);
      err.status = 400;
      return cb(err);
    }
    cb(null, true);
  },
});

const animalUpload = upload.fields([
  { name: 'mainImage', maxCount: 1 },
  { name: 'extraImages', maxCount: 4 },
  { name: 'video', maxCount: 1 },
]);

module.exports = { animalUpload };
