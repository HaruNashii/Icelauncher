// ============ IMPORTS ============
use iced::{Element, Length};
use iced::widget::{mouse_area, space};




// ============ CRATES ============
use crate::helpers::layout::{assemble_layout, build_window_panel};
use crate::helpers::results::build_results_block;
use crate::helpers::search_bar::build_search_bar;
use crate::{AppData, Message};




// ============ FUNCTIONS ============
pub fn view(app: &AppData, id: iced::window::Id) -> Element<'_, Message>
{
	if app.backdrop_id == Some(id)
	{
		return build_backdrop();
	}

	let search_bar = build_search_bar(app);
	let results_block = build_results_block(app);
	let content = assemble_layout(app, search_bar, results_block);
	build_window_panel(app, content)
}



// Empty and see-through, covers the whole screen. Any click on it closes the launcher.
fn build_backdrop<'a>() -> Element<'a, Message>
{
	mouse_area(space().width(Length::Fill).height(Length::Fill))
		.on_press(Message::Close)
		.on_right_press(Message::Close)
		.on_middle_press(Message::Close)
		.into()
}
