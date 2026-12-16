def total_points(*scores):
    total = 0

    for score in scores:
        total += score

    return total


def average_score(*scores):
    if len(scores) == 0:
        return 0

    return total_points(*scores) / len(scores)


def student_card(name, **details):
    print(name)

    for key, value in details.items():
        print(key, value)


scores = [12, 15, 18]
print(average_score(*scores))

info = {
    "age": 19,
    "course": "Python"
}

student_card("Sara", **info)