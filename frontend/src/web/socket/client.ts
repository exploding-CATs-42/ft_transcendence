import { io } from "socket.io-client";

const wsUrl = "/";
export const socket = io(wsUrl, {
  autoConnect: false,
});
