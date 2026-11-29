import { Router } from 'express';

export function createSatuSehatRouter({ client, requireAppKey }) {
  const router = Router();

  // 1. Cari Pasien Berdasarkan NIK (16 digit)
  router.get('/patients', requireAppKey, async (req, res) => {
    const nik = String(req.query.nik || '').trim();
    if (!/^\d{16}$/.test(nik)) {
      return res.status(400).json({ error: 'NIK harus 16 digit angka' });
    }
    try {
      const result = await client.searchPatientByNik(nik);
      return res.json(result);
    } catch (e) {
      return res.status(e.status || 502).json({ error: e.message, details: e.details });
    }
  });

  // 2. Ambil Pasien Berdasarkan IHS Number
  router.get('/patients/:ihs', requireAppKey, async (req, res) => {
    try {
      const result = await client.getPatient(req.params.ihs);
      return res.json(result);
    } catch (e) {
      return res.status(e.status || 502).json({ error: e.message, details: e.details });
    }
  });

  // 3. Mendaftarkan Pasien Anak Baru (POST /Patient)
  router.post('/patients', requireAppKey, async (req, res) => {
    const { nik, name, gender, birthDate, address, city } = req.body || {};
    const cleanNik = String(nik || '').trim();
    if (!/^\d{16}$/.test(cleanNik)) {
      return res.status(400).json({ error: 'NIK anak wajib 16 digit angka' });
    }
    try {
      // Cek dulu apakah NIK sudah terdaftar di SATUSEHAT
      try {
        const searchRes = await client.searchPatientByNik(cleanNik);
        const existingIhs = searchRes.entry?.[0]?.resource?.id;
        if (existingIhs) {
          console.log(`[OK] Pasien sudah terdaftar di SATUSEHAT. Mengambil IHS: ${existingIhs}`);
          return res.status(200).json({
            status: 'success',
            ihsNumber: existingIhs,
            patient: searchRes.entry[0].resource,
          });
        }
      } catch (_) {}

      const result = await client.createPatientByNik({
        nik: cleanNik,
        name,
        gender,
        birthDate,
        address,
        city,
      });
      console.log(`[OK] Pasien baru berhasil didaftarkan di SATUSEHAT! IHS: ${result.id}`);
      return res.status(201).json({
        status: 'success',
        ihsNumber: result.id,
        patient: result,
      });
    } catch (e) {
      return res.status(e.status || 502).json({ error: e.message, details: e.details });
    }
  });

  // 4. Mengirim Data Pengukuran Antropometri Anak (BB, TB, Lingkar Kepala)
  router.post('/children/growth', requireAppKey, async (req, res) => {
    const { patientIhs, weightKg, heightCm, headCircumferenceCm, recordDate } = req.body || {};
    if (!patientIhs) {
      return res.status(400).json({ error: 'patientIhs wajib diisi' });
    }
    try {
      const growth = await client.recordChildGrowth({
        patientIhs,
        weightKg,
        heightCm,
        headCircumferenceCm,
        recordDate,
      });
      return res.status(201).json({
        status: 'success',
        patientIhs,
        observations: {
          weightId: growth.weight?.id || null,
          heightId: growth.height?.id || null,
          headCircumferenceId: growth.headCircumference?.id || null,
        },
      });
    } catch (e) {
      return res.status(e.status || 502).json({ error: e.message, details: e.details });
    }
  });

  // 5. Sinkronisasi Data Profil Anak (Cari IHS / Daftarkan Baru + Simpan Antropometri)
  router.post('/children/sync-profile', requireAppKey, async (req, res) => {
    const {
      nik,
      name,
      gender,
      birthDate,
      address,
      city,
      weightKg,
      heightCm,
      headCircumferenceCm,
      recordDate,
    } = req.body || {};
    const cleanNik = String(nik || '').trim();
    if (!/^\d{16}$/.test(cleanNik)) {
      return res.status(400).json({ error: 'NIK anak wajib 16 digit angka' });
    }

    try {
      console.log(`[LOG SATUSEHAT] Memproses Sinkronisasi Profil Anak NIK: ${cleanNik}`);

      let patientIhs = null;
      let patientName = name;

      const searchResult = await client.searchPatientByNik(cleanNik);
      const existing = searchResult.entry?.[0]?.resource;

      if (existing && existing.id) {
        patientIhs = existing.id;
        patientName = existing.name?.[0]?.text || patientName;
        console.log(`[OK] Pasien sudah terdaftar di SATUSEHAT. IHS: ${patientIhs}`);
      } else {
        console.log('[INFO] Pasien belum terdaftar. Mendaftarkan pasien baru ke SATUSEHAT...');
        const newPatient = await client.createPatientByNik({
          nik: cleanNik,
          name: patientName,
          gender,
          birthDate,
          address,
          city,
        });
        patientIhs = newPatient.id;
        console.log(`[OK] Pasien baru berhasil didaftarkan! IHS: ${patientIhs}`);
      }

      let growthResult = {};
      if (weightKg != null || heightCm != null || headCircumferenceCm != null) {
        growthResult = await client.recordChildGrowth({
          patientIhs,
          weightKg,
          heightCm,
          headCircumferenceCm,
          recordDate,
        });
        console.log('[OK] Data Pertumbuhan Anak berhasil dicatat ke SATUSEHAT!');
      }

      return res.status(201).json({
        status: 'success',
        patientIhs,
        patientName,
        observations: {
          weightId: growthResult.weight?.id || null,
          heightId: growthResult.height?.id || null,
          headCircumferenceId: growthResult.headCircumference?.id || null,
        },
      });
    } catch (e) {
      console.error('[ERROR] Gagal memproses data anak:', e.message);
      return res.status(e.status || 502).json({ error: e.message, details: e.details });
    }
  });

  return router;
}
