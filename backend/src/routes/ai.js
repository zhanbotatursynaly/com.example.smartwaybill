const express = require('express');
const multer = require('multer');
const OpenAI = require('openai');
const fs = require('fs');
const authMiddleware = require('../middleware/auth');

const router = express.Router();
const upload = multer({ dest: 'uploads/', limits: { fileSize: 10 * 1024 * 1024 } });
const openai = new OpenAI({ apiKey: process.env.OPENAI_API_KEY });

router.use(authMiddleware);

// POST /ai/extract — OCR + AI extraction
router.post('/extract', upload.single('document'), async (req, res) => {
  try {
    if (!req.file) return res.status(400).json({ error: 'No file uploaded' });

    const imageData = fs.readFileSync(req.file.path);
    const base64Image = imageData.toString('base64');
    const mimeType = req.file.mimetype || 'image/jpeg';

    const response = await openai.chat.completions.create({
      model: 'gpt-4-vision-preview',
      max_tokens: 1000,
      messages: [{
        role: 'user',
        content: [
          {
            type: 'text',
            text: `Extract structured cargo data from this shipping document (CMR/TTN/waybill).
Return ONLY valid JSON with these fields:
{
  "cargo_name": "string",
  "weight": number,
  "weight_unit": "kg|ton|g",
  "quantity": number,
  "quantity_unit": "string",
  "hs_code": "string or null",
  "sender_name": "string or null",
  "receiver_name": "string or null",
  "origin": "string or null",
  "destination": "string or null",
  "vehicle_number": "string or null",
  "driver_name": "string or null"
}
Return ONLY the JSON, no markdown, no explanation.`
          },
          { type: 'image_url', image_url: { url: `data:${mimeType};base64,${base64Image}` } }
        ]
      }]
    });

    fs.unlinkSync(req.file.path); // cleanup

    const text = response.choices[0].message.content;
    const extracted = JSON.parse(text);
    res.json({ extracted_data: extracted });
  } catch (e) {
    if (req.file?.path) try { fs.unlinkSync(req.file.path); } catch (_) {}
    console.error('OCR error:', e);
    res.status(500).json({ error: 'Extraction failed', message: e.message });
  }
});

// POST /ai/compare — backend comparison (fallback/secondary)
router.post('/compare', async (req, res) => {
  try {
    const { paper_data, electronic_data } = req.body;
    if (!paper_data || !electronic_data) return res.status(400).json({ error: 'Both documents required' });

    // Use the same logic as the Flutter side (reimplemented here)
    const mismatches = [];
    
    // Cargo name
    if (paper_data.cargo_name?.toLowerCase() !== electronic_data.cargo_name?.toLowerCase()) {
      mismatches.push({
        field: 'Cargo Name',
        paper_value: paper_data.cargo_name,
        electronic_value: electronic_data.cargo_name,
        severity: 'high',
        description: 'Cargo names do not match'
      });
    }

    // Weight (normalize to kg)
    const normalizeKg = (val, unit) => {
      if (!val) return 0;
      unit = (unit || 'kg').toLowerCase();
      if (unit === 'ton' || unit === 'tonne' || unit === 'т') return val * 1000;
      if (unit === 'g') return val / 1000;
      return val;
    };
    const kg1 = normalizeKg(paper_data.weight, paper_data.weight_unit);
    const kg2 = normalizeKg(electronic_data.weight, electronic_data.weight_unit);
    if (kg1 > 0 && kg2 > 0 && Math.abs(kg1 - kg2) / Math.max(kg1, kg2) > 0.02) {
      mismatches.push({
        field: 'Weight',
        paper_value: `${paper_data.weight} ${paper_data.weight_unit}`,
        electronic_value: `${electronic_data.weight} ${electronic_data.weight_unit}`,
        severity: Math.abs(kg1 - kg2) / Math.max(kg1, kg2) > 0.1 ? 'critical' : 'medium',
        description: `Weight differs by ${((Math.abs(kg1 - kg2) / Math.max(kg1, kg2)) * 100).toFixed(1)}%`
      });
    }

    // HS Code
    if (paper_data.hs_code && electronic_data.hs_code && paper_data.hs_code !== electronic_data.hs_code) {
      mismatches.push({
        field: 'HS Code',
        paper_value: paper_data.hs_code,
        electronic_value: electronic_data.hs_code,
        severity: 'critical',
        description: 'HS codes differ — customs will reject'
      });
    }

    res.json({ mismatches });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

module.exports = router;
