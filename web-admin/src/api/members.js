import request from '../utils/request';

/**
 * 会员领域 API (V6 智策版)
 */

// 会员列表/搜索
export function getMemberList(params) {
  return request({
    url: '/members',
    method: 'get',
    params
  });
}

// 获取会员基础详情
export function getMemberDetail(phone) {
  return request({
    url: `/members/${phone}`,
    method: 'get'
  });
}

// 获取会员名下的所有卡包
export function getMemberCards(phone) {
  return request({
    url: `/members/${phone}/cards`,
    method: 'get'
  });
}

// 获取会员的操作记录 / 财务流水
export function getMemberConsumptions(phone) {
  return request({
    url: `/members/${phone}/consumptions`,
    method: 'get'
  });
}

// 更新会员信息
export function updateMember(phone, data) {
  return request({
    url: `/members/${phone}`,
    method: 'put',
    data
  });
}
