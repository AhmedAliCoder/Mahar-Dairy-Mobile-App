import assert from 'node:assert/strict';
import { after, afterEach, before, test } from 'node:test';
import { createServer } from 'node:http';
import { mkdtemp, readdir, rm, unlink } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';

const uploadDirectory = await mkdtemp(path.join(os.tmpdir(), 'mahar-animal-upload-'));
process.env.UPLOAD_DIRECTORY = uploadDirectory;

const { createApp } = await import('../src/app.js');
const { createAccessToken } = await import('../src/auth.js');

const sellerId = 'f67c26f5-49e9-4ccf-a82e-a25dc02cd491';
const animalId = '20971723-b855-4404-99c6-68525a4edab9';
let server;
let baseUrl;
let failAnimalInsert = false;
let failCreatedAnimalRead = false;
let lastAnimalInsertValues;
let insertedMediaValues = [];
let transactionCommands = [];
const pricePredictor = async () => ({
  predictedPrice: 123456,
  modelVersion: 'test-model-version',
});
const healthPredictor = async () => ({
  predictedHealth: 'Excellent',
  confidence: 0.79,
  modelVersion: 'test-health-model-version',
});

const pool = {
  async query(sql) {
    if (sql.includes('SELECT a.owner_id, a.status')) {
      return { rows: [{ owner_id: sellerId, status: 'pending' }] };
    }
    throw new Error(`Unexpected query in animal upload test: ${sql}`);
  },
  async connect() {
    return {
      async query(sql, values = []) {
        if (sql === 'BEGIN' || sql === 'COMMIT' || sql === 'ROLLBACK') {
          transactionCommands.push(sql);
          return { rows: [] };
        }
        if (sql.includes('INSERT INTO animals')) {
          if (failAnimalInsert) {
            throw new Error(
              'simulated database failure: postgres://db-user:db-password@db.example/mahar',
            );
          }
          lastAnimalInsertValues = values;
          return { rows: [{ id: animalId }] };
        }
        if (sql.includes('INSERT INTO animal_media')) {
          insertedMediaValues.push(values);
          return { rows: [] };
        }
        if (sql.includes('FROM animals a') && sql.includes('WHERE a.id = $1')) {
          if (failCreatedAnimalRead) {
            throw new Error('simulated created animal read failure');
          }
          return { rows: [animalRow()] };
        }
        throw new Error(`Unexpected transaction query in animal upload test: ${sql}`);
      },
      release() {},
    };
  },
};

function animalRow() {
  return {
    id: animalId,
    owner_id: sellerId,
    animal_type: 'Cow',
    breed: '',
    gender: '',
    age: '',
    color: '',
    weight: '',
    health: '',
    vaccination_status: '',
    vaccination_details: '',
    milk: '',
    calves: lastAnimalInsertValues?.[24]
      ? JSON.parse(lastAnimalInsertValues[24])
      : [],
    lactation: '',
    breeding_info: '',
    sale_type: 'fixed',
    start_price: null,
    bid_increment: null,
    auction_duration: null,
    auction_end_at: null,
    fixed_price: '10.00',
    discount_price: null,
    city: '',
    area: '',
    description: '',
    status: 'pending',
    moderation_note: '',
    reviewed_at: null,
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString(),
    main_image: insertedMediaValues.find((values) => values[1] === 'main_image')?.[2] ||
      '/uploads/cow.jpg',
    extra_images: [],
    video_url: '',
    ai_predicted_price: lastAnimalInsertValues?.[25] ?? null,
    ai_model_version: lastAnimalInsertValues?.[26] ?? null,
    ai_prediction_date: lastAnimalInsertValues?.[25] == null
      ? null
      : new Date().toISOString(),
    ai_predicted_health: lastAnimalInsertValues?.[27] ?? null,
    ai_health_confidence: lastAnimalInsertValues?.[28] ?? null,
    ai_health_model_version: lastAnimalInsertValues?.[29] ?? null,
    ai_health_prediction_date: lastAnimalInsertValues?.[29] == null
      ? null
      : new Date().toISOString(),
  };
}

before(async () => {
  server = createServer(createApp({ pool, pricePredictor, healthPredictor }));
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

afterEach(async () => {
  insertedMediaValues = [];
  lastAnimalInsertValues = undefined;
  transactionCommands = [];
  await Promise.all(
    (await readdir(uploadDirectory)).map((filename) =>
      unlink(path.join(uploadDirectory, filename)),
    ),
  );
});

after(async () => {
  await new Promise((resolve, reject) =>
    server.close((error) => error ? reject(error) : resolve()),
  );
  await rm(uploadDirectory, { recursive: true, force: true });
});

async function upload({ mainImage, extraImages = [], video, fields = {} } = {}) {
  const form = new FormData();
  form.set('animalType', 'Cow');
  form.set('saleType', 'fixed');
  form.set('fixedPrice', '10');
  for (const [name, value] of Object.entries(fields)) form.set(name, value);
  if (mainImage) appendFile(form, 'mainImage', mainImage);
  for (const image of extraImages) appendFile(form, 'extraImages', image);
  if (video) appendFile(form, 'video', video);
  return fetch(`${baseUrl}/api/animals`, {
    method: 'POST',
    headers: { authorization: `Bearer ${createAccessToken({ id: sellerId, role: 'user' })}` },
    body: form,
  });
}

function appendFile(form, field, file) {
  form.append(field, new Blob([file.bytes], { type: file.mime }), file.filename);
}

const jpg = {
  filename: 'cow.jpg',
  mime: 'image/jpeg',
  bytes: Buffer.from([0xff, 0xd8, 0xff, 0xe0]),
};
const png = {
  filename: 'cow.png',
  mime: 'image/png',
  bytes: Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
};
const webp = {
  filename: 'cow.webp',
  mime: 'image/webp',
  bytes: Buffer.from('RIFF0000WEBP'),
};
const mp4 = {
  filename: 'animal.mp4',
  mime: 'video/mp4',
  bytes: Buffer.from([
    0, 0, 0, 24, 0x66, 0x74, 0x79, 0x70,
    0x69, 0x73, 0x6f, 0x6d, 0, 0, 0, 0,
    0x69, 0x73, 0x6f, 0x6d, 0, 0, 0, 0,
  ]),
};
const quicktime = {
  filename: 'animal.mov',
  mime: 'video/quicktime',
  bytes: Buffer.from([
    0, 0, 0, 20, 0x66, 0x74, 0x79, 0x70,
    0x71, 0x74, 0x20, 0x20, 0, 0, 0, 0,
    0x71, 0x74, 0x20, 0x20,
  ]),
};
const webm = {
  filename: 'animal.webm',
  mime: 'video/webm',
  bytes: Buffer.from([0x1a, 0x45, 0xdf, 0xa3, 0x93]),
};

for (const image of [jpg, png, webp]) {
  test(`accepts a valid ${image.mime} main image`, async () => {
    const response = await upload({ mainImage: image });
    assert.equal(response.status, 201);
  });
}

for (const video of [mp4, quicktime, webm]) {
  test(`accepts an optional ${video.mime} video`, async () => {
    const response = await upload({ mainImage: jpg, video });
    assert.equal(response.status, 201);
  });
}

test('allows a listing without an optional video', async () => {
  const response = await upload({ mainImage: jpg });
  assert.equal(response.status, 201);
  assert.deepEqual(insertedMediaValues.map((values) => values[1]), ['main_image']);
});

test('stores the main image, extra images, and optional video with their media types', async () => {
  const response = await upload({
    mainImage: jpg,
    extraImages: [png, webp],
    video: mp4,
  });

  assert.equal(response.status, 201);
  assert.deepEqual(
    insertedMediaValues.map((values) => values[1]),
    ['main_image', 'image', 'image', 'video'],
  );
});

test('returns an uploaded image URL that the listing owner can retrieve', async () => {
  const response = await upload({ mainImage: jpg });
  assert.equal(response.status, 201);

  const { animal } = await response.json();
  const imageResponse = await fetch(animal.mainImage, {
    headers: {
      authorization: `Bearer ${createAccessToken({ id: sellerId, role: 'user' })}`,
    },
  });

  assert.equal(imageResponse.status, 200);
  assert.match(imageResponse.headers.get('content-type'), /image\/jpeg/);
  assert.deepEqual(Buffer.from(await imageResponse.arrayBuffer()), jpg.bytes);
});

test('accepts the maximum of four extra images and rejects a fifth', async () => {
  const accepted = await upload({
    mainImage: jpg,
    extraImages: [jpg, png, webp, jpg],
  });
  assert.equal(accepted.status, 201);
  assert.equal(insertedMediaValues.length, 5);

  insertedMediaValues = [];
  const rejected = await upload({
    mainImage: jpg,
    extraImages: [jpg, png, webp, jpg, png],
  });
  assert.equal(rejected.status, 400);
  assert.equal(insertedMediaValues.length, 0);
});

test('stores auction duration and ignores client-supplied bid increments', async () => {
  const before = Date.now();
  const response = await upload({
    mainImage: jpg,
    fields: {
      saleType: 'auction',
      startPrice: '100',
      bidIncrement: '5000000',
      auctionDuration: '7',
    },
  });

  assert.equal(response.status, 201);
  assert.equal(lastAnimalInsertValues[13], 'auction');
  assert.equal(lastAnimalInsertValues[14], 100);
  assert.equal(lastAnimalInsertValues[15], 7);
  assert.ok(lastAnimalInsertValues[16] instanceof Date);
  assert.ok(lastAnimalInsertValues[16].getTime() >= before + 7 * 24 * 60 * 60 * 1000);
});

test('stores calf details with the animal listing', async () => {
  const calves = [
    {
      gender: 'Female',
      color: 'Brown',
      age: '6 months',
      weight: '80 kg',
      health: 'Good',
    },
  ];
  const response = await upload({
    mainImage: jpg,
    fields: { calves: JSON.stringify(calves) },
  });

  assert.equal(response.status, 201);
  assert.deepEqual(JSON.parse(lastAnimalInsertValues[24]), calves);
  assert.deepEqual((await response.json()).animal.calves, calves);
});

test('stores the server-generated prediction alongside its animal', async () => {
  const response = await upload({
    mainImage: jpg,
    fields: {
      breed: 'Sahiwal',
      age: '3',
      weight: '400',
      city: 'Karachi',
    },
  });

  assert.equal(response.status, 201);
  assert.equal(lastAnimalInsertValues[25], 123456);
  assert.equal(lastAnimalInsertValues[26], 'test-model-version');
  assert.equal(lastAnimalInsertValues[27], 'Excellent');
  assert.equal(lastAnimalInsertValues[28], 0.79);
  assert.equal(lastAnimalInsertValues[29], 'test-health-model-version');
  const { animal } = await response.json();
  assert.equal(animal.aiPredictedPrice, 123456);
  assert.equal(animal.aiModelVersion, 'test-model-version');
  assert.ok(animal.aiPredictionDate);
  assert.equal(animal.aiPredictedHealth, 'Excellent');
  assert.equal(animal.aiHealthConfidence, 0.79);
  assert.equal(animal.aiHealthModelVersion, 'test-health-model-version');
  assert.ok(animal.aiHealthPredictionDate);
});

test('rejects malformed calf data before inserting a listing', async () => {
  const response = await upload({
    mainImage: jpg,
    fields: { calves: 'not json' },
  });

  assert.equal(response.status, 400);
  assert.equal(lastAnimalInsertValues, undefined);
});

test('rejects invalid auction durations before inserting a listing', async () => {
  for (const auctionDuration of ['0', '91', '1.5', 'not-a-number']) {
    lastAnimalInsertValues = undefined;
    const response = await upload({
      mainImage: jpg,
      fields: {
        saleType: 'auction',
        startPrice: '100',
        bidIncrement: '5',
        auctionDuration,
      },
    });

    assert.equal(response.status, 400, `duration ${auctionDuration}`);
    assert.equal(lastAnimalInsertValues, undefined);
    assert.match((await response.json()).error, /auctionDuration must be between 1 and 90 days/);
  }
});

test('creates a pending listing for the authenticated user, not a posted ownerId', async () => {
  const response = await upload({
    mainImage: jpg,
    fields: { ownerId: 'untrusted-client-owner' },
  });
  assert.equal(response.status, 201);
  assert.equal(lastAnimalInsertValues[0], sellerId);
  assert.equal(lastAnimalInsertValues[22], 'pending');
});

test('rejects unauthenticated animal creation', async () => {
  const form = new FormData();
  form.set('animalType', 'Cow');
  const response = await fetch(`${baseUrl}/api/animals`, {
    method: 'POST',
    body: form,
  });
  assert.equal(response.status, 401);
});

test('returns a sanitized server error if animal creation fails', async () => {
  const loggedErrors = [];
  const originalConsoleError = console.error;
  console.error = (...args) => loggedErrors.push(args);
  failAnimalInsert = true;
  try {
    const response = await upload({ mainImage: jpg });
    assert.equal(response.status, 500);
    assert.deepEqual(await response.json(), {
      error: 'An unexpected server error occurred.',
    });
    const [details] = loggedErrors[0];
    assert.equal(details.operation, 'animal creation: insert animal');
    assert.match(details.message, /simulated database failure/);
    assert.doesNotMatch(details.message, /db-password/);
    assert.doesNotMatch(details.stack, /db-password/);
  } finally {
    failAnimalInsert = false;
    console.error = originalConsoleError;
  }
});

test('rolls back animal creation if the created listing cannot be read', async () => {
  failCreatedAnimalRead = true;
  try {
    const response = await upload({ mainImage: jpg });
    assert.equal(response.status, 500);
    assert.deepEqual(transactionCommands, ['BEGIN', 'ROLLBACK']);
    assert.equal((await readdir(uploadDirectory)).length, 0);
  } finally {
    failCreatedAnimalRead = false;
  }
});

test('rejects unsupported media types', async () => {
  const response = await upload({
    mainImage: { filename: 'cow.gif', mime: 'image/gif', bytes: Buffer.from('GIF89a') },
  });
  assert.equal(response.status, 400);
  assert.match((await response.json()).error, /JPEG, PNG, or WebP/);
});

test('rejects an image with an invalid declared MIME type', async () => {
  const response = await upload({
    mainImage: { ...jpg, mime: 'application/octet-stream' },
  });
  assert.equal(response.status, 400);
});

test('rejects an image whose extension, declared type, and signature disagree', async () => {
  const response = await upload({
    mainImage: { ...jpg, mime: 'image/png' },
  });
  assert.equal(response.status, 400);
});

test('rejects a missing main image', async () => {
  const response = await upload();
  assert.equal(response.status, 400);
  assert.match((await response.json()).error, /main image is required/i);
});

test('requires a main image even when a video is uploaded', async () => {
  const response = await upload({ video: mp4 });
  assert.equal(response.status, 400);
});

test('rejects files larger than 50 MB', async () => {
  const response = await upload({
    mainImage: {
      filename: 'large.jpg',
      mime: 'image/jpeg',
      bytes: Buffer.alloc(50 * 1024 * 1024 + 1),
    },
  });
  assert.equal(response.status, 400);
  assert.match((await response.json()).error, /50 MB limit/);
});
