/**
 * Media Utility - V6 Pencil System
 * Handles URL patching and JSON media field parsing
 */

const MEDIA_FIELDS = [
  'avatar', 'images', 'image', 'image_url', 'video_url', 'video_cover', 
  'cover', 'url', 'icon', 'qr_code', 'background_image'
];

/**
 * Patch media URLs in an object or array recursively
 * @param {any} data - The data to patch
 * @param {object} req - Express request object to get host
 * @returns {any} Patched data
 */
const patchMediaUrls = (data, req) => {
  if (!data || !req) return data;
  
  const host = req.protocol + '://' + req.get('host');

  const getFullUrl = (val) => {
    if (!val || typeof val !== 'string') return val;
    // 1. 如果已经是完整URL（包含 http 或 https），直接返回
    if (val.startsWith('http') || val.startsWith('https:')) return val;
    // 2. 如果是 Base64，直接返回
    if (val.startsWith('data:')) return val;
    
    // 3. 补全逻辑：如果是以 /uploads 开头的路径，且没有 Host
    const cleanPath = val.startsWith('/') ? val : '/' + val;
    return host + cleanPath;
  };

  const processValue = (key, value) => {
    // Handle JSON strings for images field
    if (key === 'images' && typeof value === 'string' && value.startsWith('[')) {
      try {
        const parsed = JSON.parse(value);
        if (Array.isArray(parsed)) {
          return parsed.map(img => getFullUrl(img));
        }
      } catch (e) {
        return value;
      }
    }

    if (MEDIA_FIELDS.includes(key)) {
      if (Array.isArray(value)) {
        return value.map(item => getFullUrl(item));
      }
      return getFullUrl(value);
    }
    
    return process(value);
  };

  const process = (item) => {
    if (Array.isArray(item)) {
      return item.map(process);
    } else if (item !== null && typeof item === 'object' && !(item instanceof Date)) {
      const newItem = {};
      for (const [key, value] of Object.entries(item)) {
        newItem[key] = processValue(key, value);
      }
      return newItem;
    }
    return item;
  };

  return process(data);
};

module.exports = {
  patchMediaUrls,
  MEDIA_FIELDS
};
