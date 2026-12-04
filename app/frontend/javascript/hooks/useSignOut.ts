import { useContext } from "react";
import axios from "axios";
import { TicketContext } from "../application";
import UserStore from "../actions/userStore";
import ResourceStore from "../actions/resourceStore";
import { queryClient } from "../utils/network";
import { createStandardErrorMessage } from "../components/ComponentLibrary/FlashMessages";

export const SIGN_OUT_EVENT = "ticketmule:sign-out";

const useSignOut = () => {
    const { dispatch } = useContext(TicketContext);

    return async () => {
        try {
            const csrfToken = document.querySelector<HTMLMetaElement>('meta[name="csrf-token"]')?.content;
            await axios.delete("/api/v1/users/sign_out", {
                headers: { Accept: "application/json", ...(csrfToken ? { "X-CSRF-Token": csrfToken } : {}) },
            });
            queryClient.clear();
            dispatch({action_fn: UserStore.setUser, user: null});
            localStorage.setItem(SIGN_OUT_EVENT, `${Date.now()}`);
        } catch (error) {
            console.error("Sign out failed", error);
            dispatch({action_fn: ResourceStore.setFlashMsg,
                flashMsg: createStandardErrorMessage("Unable to sign out. Please try again.")});
        }
    };
};

export default useSignOut;
