import React, { ComponentType } from "react";
import KebabMenu from "Components/KebabMenu";
import { updateExistingPaMessage } from "Utils/api";
import type { PaMessage } from "Models/pa_message";
import moment from "moment-timezone";
import cx from "classnames";
import { useNavigate } from "react-router";
import { Dropdown, FormCheck } from "react-bootstrap";
import * as messageTableStyles from "Styles/message-table.module.scss";
import { Alert } from "Models/alert";
import { getAlertEarliestStartLatestEnd } from "../../../util";

function isAlert(item: PaMessage | Alert): item is Alert {
  return !!(item as Alert).effect;
}

interface PaMessageRowProps {
  item: PaMessage | Alert;
  onEndNow: () => void;
  onError: () => void;
  showMoreActions: boolean;
  onUpdate: () => void;
  setErrorMessage: (message: string | null) => void;
  isReadOnly: boolean;
}

const PaMessageRow: ComponentType<PaMessageRowProps> = ({
  item,
  onEndNow,
  onError,
  showMoreActions,
  onUpdate,
  setErrorMessage,
  isReadOnly,
}: PaMessageRowProps) => {
  const navigate = useNavigate();

  const endMessage = (paMessage: PaMessage) => {
    updateExistingPaMessage(paMessage.id, {
      ...paMessage,
      end_datetime: moment().utc().add(-1, "second").toISOString(),
    }).then(({ status }) => {
      if (status === 200) {
        onEndNow();
      } else {
        onError();
      }
    });
  };

  const renderStartEnd = () => {
    const [start, end] = isAlert(item)
      ? getAlertEarliestStartLatestEnd(item.active_period)
      : [
          new Date(item.start_datetime).toLocaleString().replace(",", ""),
          item.end_datetime
            ? new Date(item.end_datetime).toLocaleString().replace(",", "")
            : `At end of alert ${item.alert_id}`,
        ];
    return (
      <>
        {start}
        <br />
        {end}
      </>
    );
  };

  return (
    <tr
      className={!isAlert(item) && messageTableStyles.row}
      onClick={() => !isAlert(item) && navigate(`/pa-messages/${item.id}/edit`)}
    >
      <td className={messageTableStyles.message}>
        {isAlert(item) ? (
          `Trains are experiencing delays of ${item.severity_string} due to ${item.cause_string}.`
        ) : (
          <a
            href={`/pa-messages/${item.id}/edit`}
            onClick={(e) => e.stopPropagation()}
          >
            {item.visual_text}
          </a>
        )}
      </td>
      <td className={messageTableStyles.interval}>
        {isAlert(item) ? 4 : item.interval_in_minutes} min
      </td>
      <td className={messageTableStyles.startEnd}>{renderStartEnd()}</td>
      {showMoreActions && !isAlert(item) && (
        <>
          <td className={messageTableStyles.actions}>
            <div
              className={`pause-active-switch-container`}
              onClick={async (e) => {
                e.stopPropagation();
                if (isReadOnly) {
                  return;
                }
                try {
                  const change = { paused: !item.paused };
                  await updateExistingPaMessage(item.id, change);
                  onUpdate();
                } catch (error) {
                  setErrorMessage((error as Error).message);
                }
              }}
            >
              <FormCheck
                className={"pause-active-switch"}
                type="switch"
                checked={!item.paused}
                onChange={() => {}}
                disabled={isReadOnly}
              />
              <div
                className={cx("switch-text", {
                  paused: item.paused,
                  active: !item.paused,
                })}
              >
                {item.paused ? "Paused" : "Active"}
              </div>
            </div>
          </td>
          {!isReadOnly && (
            <td>
              <KebabMenu>
                <Dropdown.Item
                  className="kebab-menu-dropdown__item"
                  onClick={() => endMessage(item)}
                >
                  End Now
                </Dropdown.Item>
              </KebabMenu>
            </td>
          )}
        </>
      )}
    </tr>
  );
};

export default PaMessageRow;
