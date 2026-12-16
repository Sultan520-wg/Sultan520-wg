def subtotal(price, quantity=1):
    return price*quantity
print(subtotal(50))
print(subtotal(50,3))
def apply_discount(amount, discount=0):
    discount_amount = amount * discount / 100
    if discount< 0:
        return(" discount is outside the range")
    elif discount > 100:
        return(" discount is outside the range")
    print(discount_amount)
    return (amount-discount_amount)
   
def order_summary(price,quantity=1,discount=0):
    subtotal_amount=subtotal(price,quantity)
    final_price = apply_discount(subtotal_amount, discount)


    print(subtotal_amount)
    print(final_price)

    

    
    

    
print(apply_discount(150,10))
print(apply_discount(150, 150))
order_summary(50, 3, 10)



