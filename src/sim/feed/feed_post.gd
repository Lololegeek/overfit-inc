class_name FeedPost
extends RefCounted
## Un post publié sur Pioupiou.

var account_id: StringName
var text: String
var day: int
var likes: int
## Le post parle de l'entreprise du joueur.
var about_you: bool


func to_dict() -> Dictionary:
	return {"account": String(account_id), "text": text, "day": day, "likes": likes, "about_you": about_you}


static func from_dict(data: Dictionary) -> FeedPost:
	var post: FeedPost = FeedPost.new()
	post.account_id = SaveRead.id(data, "account")
	post.text = SaveRead.text(data, "text")
	post.day = SaveRead.int_of(data, "day")
	post.likes = SaveRead.int_of(data, "likes")
	post.about_you = SaveRead.bool_of(data, "about_you")
	return post
