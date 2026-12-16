prices = {"Mouse": 120, "Keyboard": 250, "Headset": 400}
stock = {"Mouse": 5, "Keyboard": 2, "Headset": 0}
sold = {"Mouse": 3, "Keyboard": 1}
print(prices.keys())
print(prices.values())
print(prices.items())
print(prices.get("Mouse"))
print(prices.get("laptop","Not found"))
prices.update({"Webcam":300,"cable":50})
stock.update({"Webcam":4,"cable":10})
print(prices)
print(stock)
prices["Keyboard"]=220
print(prices)
stock.setdefault("Monitor",0)
prices['Monitor']=900
print(prices)
prices.pop("cable")
stock.pop("cable")
print(prices)
prices.setdefault("test",1)
print(prices)
prices.popitem("test")
print(prices)

# 5. Create missing stock
stock.setdefault("Monitor", 0)
prices["Monitor"] = 900

stock.setdefault("Mouse", 99)
print(stock["Mouse"])

# 6. Remove a product
removed_price = prices.pop("Cable")
removed_stock = stock.pop("Cable")

print(removed_price)
print(removed_stock)

# 7. Create a temporary entry
prices["Test"] = 1

removed_item = prices.popitem()
print(removed_item)

# Checkpoint
print(prices)
print(stock)