package com.hilalsafi.cryptoclicker.ui.settings

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.ChevronRight
import androidx.compose.material.icons.rounded.Info
import androidx.compose.material.icons.rounded.UnfoldMore
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.hilalsafi.cryptoclicker.ui.design.Symbol
import com.hilalsafi.cryptoclicker.ui.design.Type
import com.hilalsafi.cryptoclicker.ui.design.semibold
import com.hilalsafi.cryptoclicker.ui.theme.gameColors
import com.hilalsafi.cryptoclicker.ui.theme.rowCard

// The pieces Settings and its pages are made of, as the iOS Form draws them: sections of rows on
// a card, each with a heading over it and a note under it.

/** A section's rows on a card (iOS: a Form section). */
@Composable
internal fun SettingsCard(modifier: Modifier = Modifier, spacing: Int = 12, content: @Composable ColumnScope.() -> Unit) {
    Column(
        modifier.fillMaxWidth().rowCard(gameColors, cornerRadius = 18.dp, padding = 14.dp),
        verticalArrangement = Arrangement.spacedBy(spacing.dp), content = content,
    )
}

/**
 * A section's heading, small and uppercase, with an info button that explains the section when
 * there's more to say (iOS: SettingsHeader with its popover).
 */
@Composable
internal fun SettingsHeader(title: String, info: String? = null) {
    var showsInfo by remember { mutableStateOf(false) }
    Row(Modifier.fillMaxWidth().padding(start = 16.dp, end = 6.dp, top = 14.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(
            title.uppercase(), style = Type.footnote.semibold, color = gameColors.subtext,
            modifier = Modifier.weight(1f).padding(top = 4.dp, bottom = 6.dp).semantics { heading() },
        )
        if (info != null) {
            IconButton(onClick = { showsInfo = true }, modifier = Modifier.size(34.dp)) {
                Icon(Icons.Rounded.Info, "About $title", tint = gameColors.accent, modifier = Modifier.size(19.dp))
            }
        }
    }
    if (showsInfo && info != null) {
        AlertDialog(
            onDismissRequest = { showsInfo = false },
            title = { Text(title) },
            text = { Text(info) },
            confirmButton = { TextButton(onClick = { showsInfo = false }) { Text("OK") } },
        )
    }
}

/**
 * A row that opens a page: a white symbol on a coloured tile, a title with a line under it, and a
 * chevron (iOS: SettingsLinkLabel).
 */
@Composable
internal fun SettingsLink(title: String, detail: String?, symbol: String, color: Color, onClick: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(10.dp)).clickable(onClick = onClick).padding(vertical = 2.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Box(Modifier.size(34.dp).clip(RoundedCornerShape(9.dp)).background(color), contentAlignment = Alignment.Center) {
            Symbol(symbol, tint = Color.White, size = 20.dp)
        }
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(1.dp)) {
            Text(title, style = Type.body)
            if (detail != null) Text(detail, style = Type.subheadline, color = gameColors.subtext)
        }
        Chevron()
    }
}

/** A row that opens a page, with what's picked there on the right (iOS: NavigationLink with LabeledContent). */
@Composable
internal fun SettingsValueLink(title: String, value: String?, onClick: () -> Unit, trailing: @Composable RowScope.() -> Unit = {}) {
    Row(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(10.dp)).clickable(onClick = onClick).padding(vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Text(title, style = Type.body, modifier = Modifier.weight(1f))
        if (value != null) Text(value, style = Type.body, color = gameColors.subtext, maxLines = 1)
        trailing()
        Chevron()
    }
}

/** A plain action with a symbol (iOS: a Button with a Label in a Form), red when it [destroys]. */
@Composable
internal fun SettingsAction(title: String, symbol: String? = null, destroys: Boolean = false, enabled: Boolean = true, onClick: () -> Unit) {
    val colors = gameColors
    val tint = if (destroys) colors.loss else colors.accent
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(10.dp))
            .clickable(enabled = enabled, onClick = onClick)
            .alpha(if (enabled) 1f else 0.4f)
            .padding(vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        if (symbol != null) Symbol(symbol, tint = tint, size = 22.dp)
        Text(title, style = Type.body, color = tint)
    }
}

@Composable
private fun Chevron() {
    Icon(Icons.Rounded.ChevronRight, null, tint = gameColors.subtext.copy(alpha = 0.6f), modifier = Modifier.size(22.dp))
}

/** A switch and its label, the whole row toggling it (iOS: Toggle). */
@Composable
internal fun SettingsToggle(title: String, checked: Boolean, onChange: (Boolean) -> Unit, detail: String? = null) {
    Row(
        Modifier.fillMaxWidth().toggleable(value = checked, role = Role.Switch, onValueChange = onChange),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f).padding(end = 12.dp)) {
            Text(title, style = Type.body)
            if (detail != null) Text(detail, style = Type.subheadline, color = gameColors.subtext)
        }
        Switch(checked = checked, onCheckedChange = null)
    }
}

/** A choice from a menu, the picked one on the right (iOS: a Form's menu Picker). */
@Composable
internal fun <T> SettingsMenu(title: String, options: List<T>, selected: T, label: (T) -> String, onSelect: (T) -> Unit) {
    var open by remember { mutableStateOf(false) }
    val colors = gameColors
    Box {
        Row(
            Modifier.fillMaxWidth().clip(RoundedCornerShape(10.dp)).clickable { open = true }.padding(vertical = 4.dp),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(title, style = Type.body, modifier = Modifier.weight(1f))
            Text(label(selected), style = Type.body, color = colors.subtext)
            Icon(Icons.Rounded.UnfoldMore, null, tint = colors.subtext, modifier = Modifier.size(18.dp))
        }
        DropdownMenu(expanded = open, onDismissRequest = { open = false }) {
            options.forEach { option ->
                DropdownMenuItem(
                    text = { Text(label(option)) },
                    onClick = {
                        open = false
                        if (option != selected) onSelect(option)
                    },
                    trailingIcon = if (option == selected) {
                        { Icon(Icons.Rounded.Check, null) }
                    } else null,
                )
            }
        }
    }
}

/**
 * A page's scrolling list, at most 700 wide and centred, kept clear of the tab bar at the bottom
 * (iOS: a Form on a pushed page).
 */
@Composable
internal fun SettingsList(padding: PaddingValues, content: @Composable ColumnScope.() -> Unit) {
    Box(Modifier.fillMaxSize().verticalScroll(rememberScrollState()), contentAlignment = Alignment.TopCenter) {
        Column(
            Modifier
                .widthIn(max = 700.dp)
                .fillMaxWidth()
                .padding(horizontal = 16.dp)
                .padding(bottom = padding.calculateBottomPadding() + 28.dp),
            content = content,
        )
    }
}
