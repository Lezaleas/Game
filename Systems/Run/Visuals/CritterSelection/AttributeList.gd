extends HBoxContainer
class_name AttributeList

## All the attributes of a creature or a fighter. The main ones have bars

func show_values(attributes: Array, with_others := true) -> void:
	%OtherAttributes.visible = with_others
	for row: AttributeRow in %MainAttributes.get_children() + %OtherAttributes.get_children():
		row.show_value(attributes[row.attribute])
