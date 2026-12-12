extends GutTest
## Catalogue des applications d'Overfit OS.


func test_apps_have_unique_ids_and_pages() -> void:
	var seen: Dictionary[StringName, bool] = {}
	for app: OsApp in OsApps.all():
		assert_false(seen.has(app.id), "Identifiant en double : %s" % app.id)
		seen[app.id] = true
		assert_false(app.title.is_empty())
		assert_false(app.icon_text.is_empty())
		assert_gt(app.window_size.x, 0.0)
		var page: OsAppPage = app.create_page()
		assert_not_null(page, "%s doit créer une OsAppPage." % app.id)
		page.free()


func test_find_returns_the_app_or_null() -> void:
	assert_eq(OsApps.find(OsApps.BANK).title, "Banque")
	assert_null(OsApps.find(&"minesweeper"))
