import request from '../utils/request';

export function getReportSummary() {
  return request({
    url: '/reports/summary',
    method: 'get'
  });
}

export function getReportMemberCards(params) {
  return request({
    url: '/reports/member-cards',
    method: 'get',
    params
  });
}

export function getBookingRank(params) {
  return request({
    url: '/reports/booking-rank',
    method: 'get',
    params
  });
}

export function getCardConsumptionRank(params) {
  return request({
    url: '/reports/card-consumption-rank',
    method: 'get',
    params
  });
}

export function getSalesAnalysis(params) {
  return request({
    url: '/reports/sales-analysis',
    method: 'get',
    params
  });
}

export function getCardChangeLog(params) {
  return request({
    url: '/reports/card-change-log',
    method: 'get',
    params
  });
}
