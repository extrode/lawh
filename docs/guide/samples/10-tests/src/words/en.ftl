# The field a book's title is typed in. Up to 20 characters.
title-field = Title

# Button and menu item that add the typed book. Up to 12 characters.
add = Add

# How many books are in the list, under the field.
# @arg count: number
book-count = { $count ->
    [one] { $count } book
   *[other] { $count } books
}

# Name of the button that takes a book off the list. Assistive apps say it; the button shows `remove`.
remove-book = Remove { $title }

# The words on that button. Up to 12 characters.
remove = Remove
