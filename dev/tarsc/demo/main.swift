import Foundation

let user = User(no: 1, name: "Tars")
let data = try JSONEncoder().encode(user)
let copy = try JSONDecoder().decode(User.self, from: data)
precondition(copy.no == 1 && copy.name == "Tars")
print(copy.no, copy.name)
