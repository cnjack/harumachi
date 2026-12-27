class_name AlbumPage
extends RefCounted

static func open(book: FieldBook) -> void:
	var first:=-1
	for i in FieldAlbum.SUBJECTS.size():
		if not FieldAlbum.find(book,i):continue
		if first<0:first=i
		if FieldAlbum.record(i).is_empty():
			first=i
			break
	if first>=0:book.subject=first
	book.select_page("album")

static func _select(book: FieldBook,i: int) -> void:
	book.subject=i
	book.message("")

static func _focus(book: FieldBook) -> void:
	var target:=FieldAlbum.find(book,book.subject)
	if target:FieldPortrait.new().start(book,book.subject,target)
	else:book.message("等它出现在身边再拍。")

static func _claim(book: FieldBook) -> void:
	book.message(FieldAlbum.collect())

static func draw(book: FieldBook) -> void:
	var l:=book.left
	var r:=book.right
	var index:=book.subject
	var count:=FieldAlbum.total()
	book.heading(l,"田野相册　·　%d / 12 幅"%count,"camera")
	var grid:=book.grid(l,3,7)
	for i in FieldAlbum.SUBJECTS.size():
		var name:=FieldAlbum.title(i)
		var icon: String=FieldAlbum.ICONS[i] if i<6 else FieldAlbum.SUBJECTS[i]
		var b:=book.button(grid,"Photo%d"%i,("✓ " if not FieldAlbum.record(i).is_empty() else "")+name,_select.bind(book,i),i==index,icon)
		b.add_theme_font_size_override("font_size",19)
		b.custom_minimum_size.x=163
		b.tooltip_text="现在就能拍" if FieldAlbum.find(book,i) else FieldAlbum.hint(i)
	var level:=FieldAlbum.gift_level()
	if level<FieldAlbum.GIFTS.size():
		var n:=(level+1)*4
		book.button(l,"AlbumGift","集齐 %d 幅　·　%s"%[n,FieldJournal.contents(FieldAlbum.GIFTS[level])],_claim.bind(book),count>=n,"level_badge",count>=n)
	else:book.line(l,"十二幅都收齐了。回到原地，还能重拍。",21,FieldBook.GOLD)
	book.line(l,"拍下不同的伙伴和收成，每四幅有一份礼物。",18)
	var origin: Array=["荷塘菜园","山腰鸡舍","稻花田","荷塘北岸"]
	var where:=0 if index==0 else (1 if index<5 else (2 if index==5 else 3))
	var entry:=FieldAlbum.record(index)
	var day:="" if entry.is_empty() else "　·　第 %d 天"%int(entry.day)
	book.heading(r,"%s　·　%s%s"%[origin[where],FieldAlbum.title(index),day],"book")
	var shot:=FieldAlbum.photo(index)
	if shot:
		var image:=TextureRect.new()
		image.name="MyPhoto"
		image.texture=ImageTexture.create_from_image(shot)
		image.custom_minimum_size=Vector2(368,201)
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.add_child(image)
		image.tooltip_text=ProjectSettings.globalize_path(FieldAlbum.folder().path_join(FieldAlbum.file(index)))
	else:
		if not entry.is_empty():book.line(r,"记录还在，原片不在这台设备上。可以再拍。",18,FieldBook.GOLD)
		book.line(r,FieldAlbum.hint(index),22,FieldBook.INK)
		book.line(r,"照片由你取景，没按「收好」就不会存入相册。",19)
	var action:=book.row(r)
	if FieldAlbum.find(book,index):
		book.button(action,"AimPortrait","重新取景" if shot else "开始跟拍",_focus.bind(book),true,"camera")
	else:book.link(action,"标记"+str(origin[where]),FieldAlbum.place(index))
	book.button(action,"LeaveAlbum","回到今日",book.select_page.bind("today"))
