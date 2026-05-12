/**
 * API Response Standardizer
 * V2.0 Full Stack Optimization
 */

const { patchMediaUrls } = require('./media');

exports.success = (res, data = null, message = 'Success', req = null) => {
  let processedData = data;
  if (req && data) {
    processedData = patchMediaUrls(data, req);
  }
  
  return res.json({
    success: true,
    data: processedData,
    message,
    timestamp: new Date().toISOString()
  });
};

exports.error = (res, message = 'Internal Server Error', errorCode = 500, data = null) => {
  return res.status(errorCode >= 100 && errorCode < 600 ? errorCode : 500).json({
    success: false,
    message,
    errorCode,
    data,
    timestamp: new Date().toISOString()
  });
};
