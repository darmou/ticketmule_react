import React, { useEffect, useRef, useState } from "react";
import { Route, Routes, useLocation, useNavigate } from "react-router-dom";
import IdleTimer from "react-idle-timer";
import styled from "styled-components";
import Login from "./Login";
import Header from "./Header";
import Dashboard from "./Dashboard";
import { withCookies } from 'react-cookie';
import PropTypes from "prop-types";
import { TicketContext } from "../application";
import TicketDash from "./Tickets/TicketDash";
import TicketNew from "./Tickets/TicketNew";
import TicketEdit from "./Tickets/TicketEdit";
import Tickets from "./Tickets/Tickets";
import ResourceStore from "../actions/resourceStore";
import Ticket from "./Tickets/Ticket";
import TicketControls from "./Tickets/TicketControls";
import ContactRoutes from "./Contacts/ContactRoutes";
import UserRoutes from "./Users/UsersRoutes";
import Admin from "./Admin/Admin";
import UserStore from "../actions/userStore";
import AdminOptions from "./Admin/AdminOptions";
import AdminUsers from "./Admin/AdminUsers";
import { TIMEOUT } from "./ComponentLibrary/FlashMessages";
import { AResourceStyled } from "./ComponentLibrary/Resources";
import Forgot from "./Forgot";
import { OptionTypes, RESOURCE_TYPES } from "../types/types";
import ResetPassword from "./ResetPassword";
import { getQueryKey, stringToBoolean } from "../utils/displayUtils";
import { queryClient } from "../utils/network";
import { QueryClientProvider } from 'react-query'
import axios from "axios";
import useSignOut, { SIGN_OUT_EVENT } from "../hooks/useSignOut";

const SESSION_TIMEOUT = 300000; //5 mins

const TicketsPanels = styled.div`
    float: left;
    margin: 15px 0 60px 15px;
    width: calc(75% - 15px);
`;

const TicketsPanel = styled(AResourceStyled)`
    float: none;
    margin: 0;
    width: 100%;
    min-height: 0;
`;

const TicketsLayout = ({children}: {children: React.ReactNode}) => (
    <TicketsPanels>
        <TicketsPanel id="tickets-panel">{children}</TicketsPanel>
        <div id="ticket-filter-panel"/>
    </TicketsPanels>
);

function BaseApp ({context}) {
    const navigate = useNavigate();
    const location = useLocation();
    const [isTimeout, setIsTimeout] = useState(false);
    const { state, dispatch } = context;
    const { user, flashMsg } = state;
    const idleTimer = useRef();
    const signOut = useSignOut();
    const [restoringSession, setRestoringSession] = useState(!sessionStorage.getItem("authentication_token"));

    useEffect(() => {
        let cancelled = false;
        if (!sessionStorage.getItem("authentication_token")) {
            axios.get("/api/v1/session", {
                headers: { Accept: "application/json" },
                validateStatus: status => status === 200 || status === 401,
            }).then(response => {
                if (!cancelled && response.status === 200) {
                    dispatch({action_fn: UserStore.setUser, user: response.data});
                }
            }).catch(error => {
                console.error("Session restoration failed", error);
                if (!cancelled) {
                    dispatch({action_fn: ResourceStore.setFlashMsg,
                        flashMsg: "Unable to restore your session. Please sign in again."});
                }
            }).then(() => {
                if (!cancelled) setRestoringSession(false);
            });
        }
        const onStorage = (event: StorageEvent) => {
            if (event.key === SIGN_OUT_EVENT) {
                queryClient.clear();
                dispatch({action_fn: UserStore.setUser, user: null});
            }
        };
        window.addEventListener("storage", onStorage);
        return () => {
            cancelled = true;
            window.removeEventListener("storage", onStorage);
        };
    }, [dispatch]);

    useEffect(() => {
        if (!user?.id) return;

        const source = new EventSource("/api/v1/watch");
        const refresh = (queryKey: string) => {
            queryClient.invalidateQueries(queryKey, { exact: true }).catch(console.error);
        };
        const refreshAll = () => {
            [RESOURCE_TYPES.TICKET, RESOURCE_TYPES.USER, RESOURCE_TYPES.CONTACT].forEach(resource => {
                refresh(`${resource}s`);
                refresh(getQueryKey(resource));
            });
            refresh("options");
        };

        source.addEventListener("ready", refreshAll);
        for (const resource of [RESOURCE_TYPES.TICKET, RESOURCE_TYPES.USER, RESOURCE_TYPES.CONTACT]) {
            source.addEventListener(resource, () => {
                refresh(`${resource}s`);
                refresh(getQueryKey(resource));
                if (resource !== RESOURCE_TYPES.TICKET) refresh("options");
            });
        }
        source.onerror = () => {
            if (source.readyState === EventSource.CLOSED) {
                console.error("Live updates disconnected. Reload the page after signing in again.");
            }
        };

        return () => source.close();
    }, [user?.id]);

    useEffect(() => {
        if (!user && !restoringSession) {
            if (sessionStorage.getItem("authentication_token")) {
                const theUser = {
                    email: sessionStorage.getItem("email"),
                    authentication_token: sessionStorage.getItem("authentication_token"),
                    username: sessionStorage.getItem("username"),
                    admin: stringToBoolean(sessionStorage.getItem("admin")),
                    id: sessionStorage.getItem("id")
                };
                dispatch({action_fn: UserStore.setUser, user: theUser});
            } else { // Woops no user available navigate to login page if not a public route
                const publicRoutes = ['/','/reset_password', '/forgot'];
                if (!(publicRoutes.includes(location.pathname) || location.pathname.startsWith('/rails'))) {
                    navigate("/");
                }
            }
        }
        if (flashMsg) {
            setTimeout(() => {
                dispatch({action_fn: ResourceStore.setFlashMsg, flashMsg: null});
            }, TIMEOUT);
        }
    }, [ResourceStore, user, flashMsg, dispatch, TIMEOUT, restoringSession]);

    const _onActionOrActive = () => {
        setIsTimeout(false);
    };

    const _onIdle = () => {
        if (isTimeout && user) {
            void signOut();
        } else {
            if (idleTimer.current != null) {
                // @ts-ignore
                idleTimer.current.reset();
            }
            setIsTimeout(true);
        }
    };

    const Dash = (user != null)
        ? Dashboard : Login;

    const AppWrapper = (user == null) ? React.Fragment
        : location.pathname.replace(/\/$/, "") === "/tickets" ? TicketsLayout : AResourceStyled;

    if (restoringSession) return <p role="status">Restoring session...</p>;

    return (<AppStyled>
        <IdleTimer  // @ts-ignore
            ref = {ref => idleTimer.current = ref }
            element={document}
            onActive={_onActionOrActive}
            onIdle={_onIdle}
            onAction={_onActionOrActive}
            debounce={250}
            timeout={SESSION_TIMEOUT} />
        <QueryClientProvider client={queryClient}>
                <ContentStyled>
                    <Header/>
                    <AppWrapper>
                        {(user == null) ? null : flashMsg}
                        <Routes>
                            <Route path='/tickets' element={<TicketDash/>}>
                                <Route index={true} element={<Tickets/>} />
                                <Route path='new' element={<TicketNew context={context}/>} />
                                <Route path=':slug' element={<Ticket/>} />
                                <Route path=':slug/edit' element={<TicketEdit context={context}/>} />
                            </Route>
                            <Route path='/forgot' element={<Forgot/>}/>
                            <Route path='/reset_password' element={<ResetPassword/>}/>
                            <Route path='/contacts/*' element={<ContactRoutes/>}/>
                            <Route path='/users/*' element={<UserRoutes/>}/>
                            {(user && user.admin) &&
                                <Route path='/admin' element={<Admin/>}>
                                    <Route index={true} element={<AdminOptions type={OptionTypes.GROUP}/>}/>
                                    <Route path='groups' element={<AdminOptions type={OptionTypes.GROUP}/>}/>
                                    <Route path='statuses' element={<AdminOptions type={OptionTypes.STATUS}/>}/>
                                    <Route path='priorities' element={<AdminOptions type={OptionTypes.PRIORITY}/>}/>
                                    <Route path='time_types' element={<AdminOptions type={OptionTypes.TIME_TYPE}/>}/>
                                    <Route path='users' element={<AdminUsers/>}/>
                                </Route>
                            }
                            <Route index={true} element={<Dash/>}/>
                        </Routes>
                    </AppWrapper>
                    <RightColumnStyled>
                        <TicketControls loggedIn={user != null}/>
                    </RightColumnStyled>
                </ContentStyled>
        </QueryClientProvider>
    </AppStyled>);
}

const AppStyled = styled.div`
  height: 100%;
  color: #333;
  font: 11px/16px Verdana,sans-serif;
`;

const ContentStyled = styled.div`
    padding-bottom: 30px;
`;

const RightColumnStyled = styled.div`
    padding: 15px;
    float: right;
    width: 25%;
    box-sizing: border-box;
`;

BaseApp.propTypes = {
    context: PropTypes.object
};

function App() {
    return (
        <TicketContext.Consumer>
            {ticketContext => <BaseApp context={ticketContext}/>}
        </TicketContext.Consumer>);
}


export default withCookies(App);