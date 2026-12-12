/*
This file is part of Telegram Desktop,
the official desktop application for the Telegram messaging service.

For license and copyright information please follow this link:
https://github.com/telegramdesktop/tdesktop/blob/master/LEGAL
*/
#include "ui/controls/jump_down_button.h"

#include "ui/effects/ripple_animation.h"
#include "ui/unread_badge_paint.h"
#include "styles/style_chat_helpers.h"

namespace Ui {

JumpDownButton::JumpDownButton(
	QWidget *parent,
	const style::TwoIconButton &st)
: RippleButton(parent, st.ripple)
, _st(st) {
	resize(_st.width, _st.height);
	setCursor(style::cur_pointer);

	hide();
}

QImage JumpDownButton::prepareRippleMask() const {
	return Ui::RippleAnimation::EllipseMask(
		QSize(_st.rippleAreaSize, _st.rippleAreaSize));
}

QPoint JumpDownButton::prepareRippleStartPosition() const {
	return mapFromGlobal(QCursor::pos()) - _st.rippleAreaPosition;
}

void JumpDownButton::onStateChanged(State was, StateChangeSource source) {
	RippleButton::onStateChanged(was, source);
	const auto active = isOver() || isDown();
	if (active != bool(was & (StateFlag::Over | StateFlag::Down))) {
		_highlight.start(
			[=] { update(); },
			active ? 0. : 1.,
			active ? 1. : 0.,
			st::historyToDownDuration,
			anim::easeOutCubic);
	}
}

void JumpDownButton::paintEvent(QPaintEvent *e) {
	auto p = QPainter(this);

	const auto active = isOver() || isDown();
	const auto level = _highlight.value(active ? 1. : 0.);
	p.setOpacity(0.82 + 0.12 * level);
	(active ? _st.iconBelowOver : _st.iconBelow).paint(
		p,
		_st.iconPosition,
		width());
	p.setOpacity(1.);

	const auto size = _st.rippleAreaSize;
	const auto lens = QRectF(
		_st.rippleAreaPosition,
		QSize(size, size)).adjusted(0.5, 0.5, -0.5, -0.5);
	auto sheen = QLinearGradient(
		lens.topLeft() + QPointF(size * 0.4 * level, 0),
		lens.bottomRight());
	sheen.setColorAt(0., QColor(255, 255, 255, 90));
	sheen.setColorAt(0.46, QColor(255, 255, 255, 0));
	sheen.setColorAt(0.78, QColor(0, 0, 0, 14));
	sheen.setColorAt(1., QColor(255, 255, 255, 54));
	p.save();
	p.setRenderHint(QPainter::Antialiasing);
	p.setBrush(sheen);
	p.setPen(QPen(QColor(255, 255, 255, 92 + qRound(65 * level)), 1.));
	p.drawEllipse(lens);
	p.restore();
	paintRipple(p, _st.rippleAreaPosition.x(), _st.rippleAreaPosition.y());
	(active
		? _st.iconAboveOver
		: _st.iconAbove).paint(p, _st.iconPosition, width());
	if (_unreadCount > 0) {
		Ui::UnreadBadgeStyle st;
		st.align = style::al_center;
		st.font = st::historyToDownBadgeFont;
		st.size = st::historyToDownBadgeSize;
		st.sizeId = Ui::UnreadBadgeSize::HistoryToDown;
		Ui::PaintUnreadBadge(p, _badgeText, width(), 0, st, 4);
	}
}

void JumpDownButton::setUnreadCount(int unreadCount) {
	if (_unreadCount != unreadCount) {
		_unreadCount = unreadCount;
		_badgeText = (unreadCount > 0)
			? QString::number(unreadCount)
			: QString();
		update();
	}
}

} // namespace Ui
