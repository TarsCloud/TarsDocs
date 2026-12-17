package main

import (
	"sync"

	"example.com/shop/gen/go/common"
	code "example.com/shop/gen/go/errors"
	"example.com/shop/gen/go/orders"
	"example.com/shop/gen/go/shop"
	"github.com/TarsCloud/TarsGo/tars"
)

type store struct {
	mu   sync.RWMutex
	rows map[int64]shop.OrderInfo
}

func (s *store) CreateOrder(o *shop.OrderInfo) (int32, error) {
	if o.Id <= 0 || o.Buyer.Id <= 0 || o.AmountCents <= 0 {
		return code.INVALID_ARGUMENT, nil
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	if _, exists := s.rows[o.Id]; exists {
		return code.ALREADY_EXISTS, nil
	}
	s.rows[o.Id] = *o
	return code.OK, nil
}

func (s *store) GetOrder(id int64, out *shop.OrderInfo) (int32, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	o, found := s.rows[id]
	if !found {
		return code.NOT_FOUND, nil
	}
	*out = o
	return code.OK, nil
}

// 按输入下标分页，保持顺序。当前页有缺失的编号时整页失败。
func (s *store) GetOrders(ids []int64, page *common.Page, out *[]shop.OrderInfo) (int32, error) {
	if page.Offset < 0 || page.Limit < 1 || page.Limit > 100 {
		return code.INVALID_ARGUMENT, nil
	}
	s.mu.RLock()
	defer s.mu.RUnlock()
	result := make([]shop.OrderInfo, 0, page.Limit)
	for i := int(page.Offset); i < len(ids) && len(result) < int(page.Limit); i++ {
		o, found := s.rows[ids[i]]
		if !found {
			return code.NOT_FOUND, nil
		}
		result = append(result, o)
	}
	*out = result
	return code.OK, nil
}

func main() {
	if cfg := tars.GetServerConfig(); cfg == nil || cfg.App != "Store" {
		panic("pass --config=shop.conf")
	}
	orders.NewOrderService().AddServant(&store{rows: make(map[int64]shop.OrderInfo)}, "Store.ShopServer.OrderObj")
	tars.Run()
}
